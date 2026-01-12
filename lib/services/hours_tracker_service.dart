import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import '../models/attendance_log.dart';
import '../models/attendance_site.dart';
import 'location_service.dart';
import 'offline_punch_store.dart';
import 'attendance_site_service.dart';

/// Service for tracking hours worked in real-time and storing periodic updates
class HoursTrackerService {
  static final HoursTrackerService _instance = HoursTrackerService._internal();
  factory HoursTrackerService() => _instance;
  HoursTrackerService._internal();

  Timer? _trackingTimer;
  Timer? _periodicStorageTimer;
  DateTime? _clockInTime;
  String? _currentUserId;
  AttendanceSite? _userSite;
  int _totalProductiveSeconds = 0; // Total seconds spent inside geofence
  DateTime? _lastTrackingTime; // Last time we stored a tracking point
  String? _lastGeoStatus; // Last geofence status
  final LocationService _locationService = LocationService();
  final OfflinePunchStore _offlineStore = OfflinePunchStore();
  final AttendanceSiteService _siteService = AttendanceSiteService();
  final Connectivity _connectivity = Connectivity();
  final SupabaseClient _supabase = SupabaseConfig.client;

  /// Start tracking hours for a user (called when clocking in)
  Future<void> startTracking(String userId, DateTime clockInTime) async {
    _currentUserId = userId;
    _clockInTime = clockInTime;
    _totalProductiveSeconds = 0;
    _lastTrackingTime = clockInTime;
    _lastGeoStatus = null;
    
    // Load user site for geofence checking
    try {
      _userSite = await _siteService.getSiteByUserId(userId);
    } catch (e) {
      print('⚠️ Failed to load user site: $e');
      _userSite = null;
    }
    
    // Start real-time tracking timer (updates every second for UI)
    _trackingTimer?.cancel();
    _trackingTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      // This will be used by UI to display real-time hours
    });

    // Start periodic storage timer (stores every 5 minutes)
    _periodicStorageTimer?.cancel();
    _periodicStorageTimer = Timer.periodic(
      const Duration(minutes: 5),
      (_) => _storePeriodicUpdate(),
    );

    // Store initial tracking point
    await _storePeriodicUpdate();
  }

  /// Stop tracking (called when clocking out)
  void stopTracking() {
    _trackingTimer?.cancel();
    _trackingTimer = null;
    _periodicStorageTimer?.cancel();
    _periodicStorageTimer = null;
    _clockInTime = null;
    _currentUserId = null;
    _userSite = null;
    _totalProductiveSeconds = 0;
    _lastTrackingTime = null;
    _lastGeoStatus = null;
  }

  /// Get current hours worked (real-time calculation)
  Duration? getCurrentHoursWorked() {
    if (_clockInTime == null) return null;
    return DateTime.now().toUtc().difference(_clockInTime!);
  }

  /// Get formatted hours worked string (e.g., "8h 30m")
  String? getFormattedHoursWorked() {
    final duration = getCurrentHoursWorked();
    if (duration == null) return null;

    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);

    if (hours > 0) {
      return '${hours}h ${minutes}m';
    } else if (minutes > 0) {
      return '${minutes}m';
    } else {
      return '0m';
    }
  }

  /// Get productive hours (time inside geofence)
  Duration? getProductiveHours() {
    if (_totalProductiveSeconds == 0) return null;
    return Duration(seconds: _totalProductiveSeconds);
  }

  /// Get formatted productive hours string (e.g., "7h 30m")
  String? getFormattedProductiveHours() {
    final duration = getProductiveHours();
    if (duration == null) return null;

    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);

    if (hours > 0) {
      return '${hours}h ${minutes}m';
    } else if (minutes > 0) {
      return '${minutes}m';
    } else {
      return '0m';
    }
  }

  /// Store periodic update (location + time) every 5 minutes
  Future<void> _storePeriodicUpdate() async {
    if (_currentUserId == null || _clockInTime == null) return;

    try {
      // Get current location
      final hasPermission = await _locationService.hasLocationPermission();
      if (!hasPermission) {
        await _locationService.requestLocationPermission();
      }

      Position? position;
      try {
        position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
          timeLimit: const Duration(seconds: 10),
        );
      } catch (e) {
        print('⚠️ Failed to get location for periodic update: $e');
        // Continue without location if it fails
      }

      final now = DateTime.now().toUtc();
      final hoursWorked = now.difference(_clockInTime!);

      // Check geofence status if we have position and site
      String? geoStatus;
      bool isInside = false;
      if (position != null && _userSite != null) {
        isInside = _locationService.isInsideGeofence(
          userLat: position.latitude,
          userLng: position.longitude,
          site: _userSite!,
        );
        geoStatus = isInside ? 'inside' : 'outside';
      }

      // Calculate productive hours based on time since last tracking point
      if (_lastTrackingTime != null) {
        final timeSinceLast = now.difference(_lastTrackingTime!);
        
        // If we were inside geofence during this period, add to productive time
        // Use current status if last status is unknown
        final wasInside = _lastGeoStatus == 'inside' || 
                         (_lastGeoStatus == null && isInside);
        
        if (wasInside || isInside) {
          // If status changed, split the time proportionally
          if (_lastGeoStatus != null && _lastGeoStatus != geoStatus) {
            // Status changed - assume half time in each state
            _totalProductiveSeconds += timeSinceLast.inSeconds ~/ 2;
          } else if (isInside || wasInside) {
            // Was inside the whole period
            _totalProductiveSeconds += timeSinceLast.inSeconds;
          }
        }
      }

      // Update tracking state
      _lastTrackingTime = now;
      _lastGeoStatus = geoStatus;

      // Check connectivity
      final connectivityResult = await _connectivity.checkConnectivity();
      final isOnline = connectivityResult != ConnectivityResult.none;

      if (isOnline) {
        // Store online
        await _storeOnline(position, hoursWorked, geoStatus, _totalProductiveSeconds);
      } else {
        // Store offline
        await _storeOffline(position, hoursWorked, geoStatus, _totalProductiveSeconds);
      }
    } catch (e) {
      print('❌ Error storing periodic update: $e');
    }
  }

  /// Store periodic update online
  Future<void> _storeOnline(
    Position? position,
    Duration hoursWorked,
    String? geoStatus,
    int productiveSeconds,
  ) async {
    try {
      final trackingData = {
        'user_id': _currentUserId,
        'clock_in_time_utc': _clockInTime!.toIso8601String(),
        'tracking_time_utc': DateTime.now().toUtc().toIso8601String(),
        'hours_worked_seconds': hoursWorked.inSeconds,
        'productive_hours_seconds': productiveSeconds,
        if (position != null) 'lat': position.latitude,
        if (position != null) 'lng': position.longitude,
        if (position != null) 'accuracy_m': position.accuracy,
        if (geoStatus != null) 'geo_status': geoStatus,
        'is_offline': false,
      };

      // Store in attendance_tracking table
      try {
        await _supabase.from('attendance_tracking').insert(trackingData);
        print('✅ Stored periodic tracking update (online): ${hoursWorked.inHours}h ${hoursWorked.inMinutes.remainder(60)}m, Productive: ${productiveSeconds ~/ 3600}h ${(productiveSeconds % 3600) ~/ 60}m, Status: $geoStatus');
      } catch (e) {
        // If table doesn't exist yet, fallback to offline storage
        print('⚠️ Tracking table not available, storing offline: $e');
        await _storeOffline(position, hoursWorked, geoStatus, productiveSeconds);
      }
    } catch (e) {
      print('❌ Error storing online tracking: $e');
      // Fallback to offline storage
      await _storeOffline(position, hoursWorked, geoStatus, productiveSeconds);
    }
  }

  /// Store periodic update offline
  Future<void> _storeOffline(
    Position? position,
    Duration hoursWorked,
    String? geoStatus,
    int productiveSeconds,
  ) async {
    try {
      // Store in Hive for offline sync
      // We'll store as a special type of punch that can be synced later
      await _offlineStore.savePunch(
        userId: _currentUserId!,
        punchType: 'TRACKING', // Special type for tracking updates
        timeUtc: DateTime.now().toUtc(),
        lat: position?.latitude,
        lng: position?.longitude,
        accuracy: position?.accuracy,
        geoStatus: geoStatus,
        remarks: 'TRACKING|${_clockInTime!.toIso8601String()}|${hoursWorked.inSeconds}|${productiveSeconds}', // Store clock in time, hours, and productive hours
      );
      
      print('✅ Stored periodic tracking update (offline): ${hoursWorked.inHours}h ${hoursWorked.inMinutes.remainder(60)}m, Productive: ${productiveSeconds ~/ 3600}h ${(productiveSeconds % 3600) ~/ 60}m, Status: $geoStatus');
    } catch (e) {
      print('❌ Error storing offline tracking: $e');
    }
  }

  /// Calculate total productive hours from clock in to clock out
  static Duration calculateProductiveHours(DateTime clockInTime, DateTime clockOutTime) {
    return clockOutTime.difference(clockInTime);
  }

  /// Calculate productive hours from tracking data (time inside geofence)
  static Future<Duration> calculateProductiveHoursFromTracking(
    String userId,
    DateTime clockInTime,
    DateTime clockOutTime,
  ) async {
    try {
      final supabase = SupabaseConfig.client;
      
      // Get all tracking points between clock in and clock out
      final response = await supabase
          .from('attendance_tracking')
          .select()
          .eq('user_id', userId)
          .eq('clock_in_time_utc', clockInTime.toIso8601String())
          .gte('tracking_time_utc', clockInTime.toIso8601String())
          .lte('tracking_time_utc', clockOutTime.toIso8601String())
          .order('tracking_time_utc');

      if (response.isEmpty) {
        // Fallback to simple calculation (assume all time is productive)
        return clockOutTime.difference(clockInTime);
      }

      // Calculate productive hours by summing time spent inside geofence
      // Each tracking point represents 5 minutes (300 seconds)
      // If geo_status is 'inside', add 5 minutes to productive time
      int productiveSeconds = 0;
      DateTime? lastTrackingTime = clockInTime;
      
      for (var point in response) {
        final trackingTime = DateTime.parse(point['tracking_time_utc'] as String);
        final geoStatus = point['geo_status'] as String?;
        
        // Calculate time since last tracking point (or clock in)
        final timeSinceLast = trackingTime.difference(lastTrackingTime!);
        
        // If inside geofence, add this time to productive hours
        if (geoStatus == 'inside') {
          productiveSeconds += timeSinceLast.inSeconds;
        }
        
        lastTrackingTime = trackingTime;
      }
      
      // Add remaining time from last tracking point to clock out
      final remainingTime = clockOutTime.difference(lastTrackingTime!);
      final lastPoint = response.last;
      final lastGeoStatus = lastPoint['geo_status'] as String?;
      if (lastGeoStatus == 'inside') {
        productiveSeconds += remainingTime.inSeconds;
      }

      return Duration(seconds: productiveSeconds);
    } catch (e) {
      print('Error calculating productive hours: $e');
      // Fallback: assume all time is productive
      return clockOutTime.difference(clockInTime);
    }
  }

  /// Calculate total hours worked from tracking data
  static Future<Duration> calculateTotalHoursFromTracking(
    String userId,
    DateTime clockInTime,
    DateTime clockOutTime,
  ) async {
    try {
      final supabase = SupabaseConfig.client;
      
      // Get last tracking point
      final response = await supabase
          .from('attendance_tracking')
          .select()
          .eq('user_id', userId)
          .eq('clock_in_time_utc', clockInTime.toIso8601String())
          .order('tracking_time_utc', ascending: false)
          .limit(1);

      if (response.isNotEmpty) {
        final lastPoint = response.first;
        final hoursWorkedSeconds = lastPoint['hours_worked_seconds'] as int?;
        
        if (hoursWorkedSeconds != null) {
          // Add time from last tracking point to clock out
          final lastTrackingTime = DateTime.parse(lastPoint['tracking_time_utc'] as String);
          final remainingTime = clockOutTime.difference(lastTrackingTime);
          return Duration(seconds: hoursWorkedSeconds + remainingTime.inSeconds);
        }
      }

      return clockOutTime.difference(clockInTime);
    } catch (e) {
      print('Error calculating total hours: $e');
      return clockOutTime.difference(clockInTime);
    }
  }

  /// Check if currently tracking
  bool get isTracking => _clockInTime != null && _currentUserId != null;

  /// Get clock in time
  DateTime? get clockInTime => _clockInTime;

  /// Dispose resources
  void dispose() {
    stopTracking();
  }
}

