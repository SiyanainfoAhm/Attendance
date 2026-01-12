import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../services/app_state.dart';
import '../services/attendance_service.dart';
import '../services/location_service.dart';
import '../services/attendance_site_service.dart';
import '../services/sync_service.dart';
import '../services/hours_tracker_service.dart';
import '../services/logs_service.dart';
import '../config/supabase_config.dart';
import '../models/punch_result.dart';
import '../models/attendance_site.dart';
import '../models/attendance_log.dart';

class AttendanceProvider with ChangeNotifier {
  AttendanceService? _attendanceService;
  AppState? _appState;
  final LocationService _locationService = LocationService();
  final AttendanceSiteService _siteService = AttendanceSiteService();
  final SyncService _syncService = SyncService();

  bool _isLoading = false;
  String? _error;
  PunchResult? _lastPunchResult;
  
  // Location and site state
  AttendanceSite? _userSite;
  Position? _currentPosition;
  bool _isMockLocation = false;
  String? _geoStatus;

  // Hours tracking
  final HoursTrackerService _hoursTracker = HoursTrackerService();
  Timer? _hoursUpdateTimer;

  bool get isLoading => _isLoading;
  String? get error => _error;
  PunchResult? get lastPunchResult => _lastPunchResult;
  AttendanceSite? get userSite => _userSite;
  Position? get currentPosition => _currentPosition;
  bool get isMockLocation => _isMockLocation;
  String? get geoStatus => _geoStatus;

  // Hours tracking getters
  bool get isTracking => _hoursTracker.isTracking;
  Duration? get currentHoursWorked => _hoursTracker.getCurrentHoursWorked();
  String? get formattedHoursWorked => _hoursTracker.getFormattedHoursWorked();
  Duration? get productiveHours => _hoursTracker.getProductiveHours();
  String? get formattedProductiveHours => _hoursTracker.getFormattedProductiveHours();
  DateTime? get clockInTime => _hoursTracker.clockInTime;

  // Clock status
  bool? _isClockedIn; // null = unknown, true = clocked in, false = clocked out
  AttendanceLog? _lastLog;

  bool get isClockedIn {
    // First check if tracking (most reliable)
    if (_hoursTracker.isTracking) return true;
    
    // Then check cached status
    if (_isClockedIn != null) return _isClockedIn!;
    
    // Default to false if unknown
    return false;
  }

  bool get isClockedOut => !isClockedIn;

  void initialize(AppState appState) {
    _appState = appState;
    _attendanceService = AttendanceService(appState);
    // Only initialize sync service if user is authenticated
    if (appState.isAuthenticated) {
      _syncService.initialize().catchError((e) {
        debugPrint('SyncService initialization error: $e');
      });
      // Check current clock status
      checkClockStatus();
    }
  }

  /// Check current clock status from last log
  Future<void> checkClockStatus() async {
    if (_appState?.userId == null) return;

    try {
      final logsService = LogsService(_appState!);
      final logs = await logsService.getMyLogs(limit: 1);
      
      if (logs.isNotEmpty) {
        _lastLog = logs.first;
        _isClockedIn = _lastLog!.isClockIn;
        
        // If last log was clock in and we're not tracking, start tracking
        if (_isClockedIn == true && !_hoursTracker.isTracking) {
          // Check if it's today's clock in
          final today = DateTime.now().toUtc();
          final clockInDate = _lastLog!.timeUtc;
          if (clockInDate.year == today.year &&
              clockInDate.month == today.month &&
              clockInDate.day == today.day) {
            // Restore tracking state
            await _hoursTracker.startTracking(_appState!.userId!, clockInDate);
            
            // Try to restore productive hours from database
            await _restoreProductiveHours(clockInDate);
            
            _hoursUpdateTimer?.cancel();
            _hoursUpdateTimer = Timer.periodic(
              const Duration(seconds: 1),
              (_) => notifyListeners(),
            );
          } else {
            // Old clock in, reset status
            _isClockedIn = false;
          }
        }
      } else {
        _isClockedIn = false;
      }
      
      notifyListeners();
    } catch (e) {
      debugPrint('Error checking clock status: $e');
      _isClockedIn = false;
      notifyListeners();
    }
  }

  /// Load user's assigned site
  Future<void> loadUserSite(String userId) async {
    _isLoading = true;
    notifyListeners();

    try {
      _userSite = await _siteService.getSiteByUserId(userId);
      // If we have a current position and site, recalculate geofence status
      if (_currentPosition != null && _userSite != null) {
        final isInside = _locationService.isInsideGeofence(
          userLat: _currentPosition!.latitude,
          userLng: _currentPosition!.longitude,
          site: _userSite!,
        );
        _geoStatus = isInside ? 'inside' : 'outside';
      }
    } catch (e) {
      _error = 'Failed to load site: ${e.toString()}';
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Update current location and check geofence
  /// Returns true if successful, false otherwise
  Future<bool> updateLocation() async {
    try {
      // Get Position directly from Geolocator
      final hasPermission = await _locationService.hasLocationPermission();
      if (!hasPermission) {
        final granted = await _locationService.requestLocationPermission();
        if (!granted) {
          _error = 'Location permission denied';
          notifyListeners();
          return false;
        }
      }

      _currentPosition = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15),
      );

      _isMockLocation = _currentPosition!.isMocked ?? false;
      
      // Check geofence if site is loaded
      if (_userSite != null) {
        final isInside = _locationService.isInsideGeofence(
          userLat: _currentPosition!.latitude,
          userLng: _currentPosition!.longitude,
          site: _userSite!,
        );
        _geoStatus = isInside ? 'inside' : 'outside';
      } else {
        // If site not loaded yet, try to load it
        if (_appState?.userId != null) {
          await loadUserSite(_appState!.userId!);
          // After loading site, check geofence again
          if (_userSite != null && _currentPosition != null) {
            final isInside = _locationService.isInsideGeofence(
              userLat: _currentPosition!.latitude,
              userLng: _currentPosition!.longitude,
              site: _userSite!,
            );
            _geoStatus = isInside ? 'inside' : 'outside';
          }
        }
      }
      
      _error = null; // Clear any previous errors
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to get location: ${e.toString()}';
      notifyListeners();
      return false;
    }
  }

  /// Check In
  Future<PunchResult> clockIn({String? remarks, String? selfiePath}) async {
    if (_attendanceService == null || _appState == null) {
      return PunchResult.error(message: 'Service not initialized');
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final clockInTime = DateTime.now().toUtc();
      _lastPunchResult = await _attendanceService!.punch(
        punchType: 'IN',
        remarks: remarks,
        selfiePath: selfiePath,
      );

      // Start hours tracking if clock in was successful
      if (_lastPunchResult!.success && _appState!.userId != null) {
        await _hoursTracker.startTracking(_appState!.userId!, clockInTime);
        _isClockedIn = true;
        
        // Start UI update timer to refresh hours display every second
        _hoursUpdateTimer?.cancel();
        _hoursUpdateTimer = Timer.periodic(
          const Duration(seconds: 1),
          (_) => notifyListeners(),
        );
      } else {
        // Store error message from PunchResult
        _error = _lastPunchResult!.message;
      }

      _isLoading = false;
      notifyListeners();
      return _lastPunchResult!;
    } catch (e) {
      _error = 'Failed to check in: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return PunchResult.error(message: _error!);
    }
  }

  /// Check Out
  Future<PunchResult> clockOut({String? remarks, String? selfiePath}) async {
    if (_attendanceService == null || _appState == null) {
      return PunchResult.error(message: 'Service not initialized');
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _lastPunchResult = await _attendanceService!.punch(
        punchType: 'OUT',
        remarks: remarks,
        selfiePath: selfiePath,
      );

      // Stop hours tracking if clock out was successful
      if (_lastPunchResult!.success) {
        _hoursTracker.stopTracking();
        _isClockedIn = false;
        _hoursUpdateTimer?.cancel();
        _hoursUpdateTimer = null;
      } else {
        // Store error message from PunchResult
        _error = _lastPunchResult!.message;
      }

      _isLoading = false;
      notifyListeners();
      return _lastPunchResult!;
    } catch (e) {
      _error = 'Failed to check out: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return PunchResult.error(message: _error!);
    }
  }

  /// Legacy method for submitting attendance (used by old screens)
  /// This wraps the new clockIn/clockOut methods
  Future<bool> submitAttendance({
    required String userId,
    required String punchType,
    String? imagePath,
    String? deviceId,
    String? remarks,
  }) async {
    final result = punchType == 'IN' 
        ? await clockIn(remarks: remarks, selfiePath: imagePath)
        : await clockOut(remarks: remarks, selfiePath: imagePath);
    
    // Error message is already stored in _error by clockIn/clockOut
    return result.success;
  }

  /// Sync offline logs
  Future<void> syncOfflineLogs() async {
    try {
      await _syncService.manualSync();
      notifyListeners();
    } catch (e) {
      _error = 'Failed to sync: ${e.toString()}';
      notifyListeners();
    }
  }

  /// Restore productive hours from database tracking data
  Future<void> _restoreProductiveHours(DateTime clockInTime) async {
    if (_appState?.userId == null) return;

    try {
      final supabase = SupabaseConfig.client;
      
      // Get last tracking point to restore productive hours
      final response = await supabase
          .from('attendance_tracking')
          .select('productive_hours_seconds')
          .eq('user_id', _appState!.userId!)
          .eq('clock_in_time_utc', clockInTime.toIso8601String())
          .order('tracking_time_utc', ascending: false)
          .limit(1);

      if (response.isNotEmpty) {
        final lastPoint = response.first;
        final productiveSeconds = lastPoint['productive_hours_seconds'] as int?;
        if (productiveSeconds != null && productiveSeconds > 0) {
          // Note: The tracker will continue accumulating from current time
          // This is just for reference - actual calculation happens in real-time
          debugPrint('Restored productive hours: ${productiveSeconds ~/ 3600}h ${(productiveSeconds % 3600) ~/ 60}m');
        }
      }
    } catch (e) {
      debugPrint('Error restoring productive hours: $e');
    }
  }
}
