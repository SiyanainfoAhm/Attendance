import 'package:geolocator/geolocator.dart';
import 'dart:async';
import 'dart:math' as math;
import '../models/location_result.dart';
import '../models/attendance_site.dart';

/// Service for location operations including GPS, permissions, and geofencing
class LocationService {
  /// Request location permissions
  /// Returns true if permission granted, false otherwise
  Future<bool> requestLocationPermission() async {
    // Check if location services are enabled
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return false;
    }

    // Check current permission status
    LocationPermission permission = await Geolocator.checkPermission();
    
    if (permission == LocationPermission.denied) {
      // Request permission
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return false;
    }

    return true;
  }

  /// Check if location permission is granted
  Future<bool> hasLocationPermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return false;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    return permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always;
  }

  /// Get current location
  /// Returns LocationResult with location data or error
  Future<LocationResult> getCurrentLocation({
    LocationAccuracy accuracy = LocationAccuracy.high,
    Duration timeLimit = const Duration(seconds: 15),
  }) async {
    try {
      // Request permission if not granted
      bool hasPermission = await requestLocationPermission();
      if (!hasPermission) {
        return LocationResult.error(
          'Location permission denied. Please enable location permissions in settings.',
        );
      }

      // Get current position
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: accuracy,
        timeLimit: timeLimit,
      );

      // Detect mock location
      bool isMock = _detectMockLocation(position);

      // Check if location is suspicious
      bool isSuspicious = _isSuspiciousLocation(position);

      return LocationResult.success(
        lat: position.latitude,
        lng: position.longitude,
        accuracyM: position.accuracy,
        isMock: isMock,
        isSuspicious: isSuspicious,
      );
    } on TimeoutException {
      return LocationResult.error(
        'Location request timed out. Please try again.',
      );
    } catch (e) {
      return LocationResult.error(
        'Failed to get location: ${e.toString()}',
      );
    }
  }

  /// Detect if location is from mock provider
  /// Uses Position.isMocked property
  bool _detectMockLocation(Position position) {
    // Check if position is explicitly marked as mocked
    if (position.isMocked != null && position.isMocked == true) {
      return true;
    }

    // Additional heuristics for mock detection
    // Very low accuracy might indicate mock location
    if (position.accuracy > 1000) {
      return true;
    }

    return false;
  }

  /// Check if location is suspicious
  /// Based on accuracy and other factors
  bool _isSuspiciousLocation(Position position) {
    // Very high accuracy value (> 100m) is suspicious
    if (position.accuracy > 100) {
      return true;
    }

    // Negative or zero accuracy is invalid
    if (position.accuracy <= 0) {
      return true;
    }

    return false;
  }

  /// Calculate distance between two coordinates using Haversine formula
  /// Returns distance in meters
  double calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const double earthRadius = 6371000; // Earth radius in meters

    // Convert degrees to radians
    double dLat = _degreesToRadians(lat2 - lat1);
    double dLon = _degreesToRadians(lon2 - lon1);

    // Haversine formula
    double a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degreesToRadians(lat1)) *
            math.cos(_degreesToRadians(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);

    double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    double distance = earthRadius * c;

    return distance;
  }

  /// Convert degrees to radians
  double _degreesToRadians(double degrees) {
    return degrees * (math.pi / 180.0);
  }

  /// Check if location is inside geofence of a site
  /// Returns true if inside, false otherwise
  bool isInsideGeofence({
    required double userLat,
    required double userLng,
    required AttendanceSite site,
  }) {
    // Check if coordinates are exactly the same or very close (within 0.1 meters)
    // This handles floating point precision issues
    const double epsilon = 0.000001; // ~0.1 meters precision
    if ((userLat - site.lat).abs() < epsilon && 
        (userLng - site.lng).abs() < epsilon) {
      return true; // Same location, definitely inside
    }

    double distance = calculateDistance(
      userLat,
      userLng,
      site.lat,
      site.lng,
    );

    // Add small epsilon to handle floating point precision in comparison
    return distance <= (site.radiusM + 0.1);
  }

  /// Check if location is inside geofence with coordinates
  /// Returns true if inside, false otherwise
  bool isInsideGeofenceCoordinates({
    required double userLat,
    required double userLng,
    required double siteLat,
    required double siteLng,
    required int radiusM,
  }) {
    // Check if coordinates are exactly the same or very close (within 0.1 meters)
    // This handles floating point precision issues
    const double epsilon = 0.000001; // ~0.1 meters precision
    if ((userLat - siteLat).abs() < epsilon && 
        (userLng - siteLng).abs() < epsilon) {
      return true; // Same location, definitely inside
    }

    double distance = calculateDistance(
      userLat,
      userLng,
      siteLat,
      siteLng,
    );

    // Add small epsilon to handle floating point precision in comparison
    return distance <= (radiusM + 0.1);
  }

  /// Get geofence status for a location against a site
  /// Returns 'inside' or 'outside'
  String getGeofenceStatus({
    required double userLat,
    required double userLng,
    required AttendanceSite site,
  }) {
    bool inside = isInsideGeofence(
      userLat: userLat,
      userLng: userLng,
      site: site,
    );

    return inside ? 'inside' : 'outside';
  }

  /// Get distance to site in meters
  double getDistanceToSite({
    required double userLat,
    required double userLng,
    required AttendanceSite site,
  }) {
    return calculateDistance(
      userLat,
      userLng,
      site.lat,
      site.lng,
    );
  }

  /// Check if location service is enabled
  Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  /// Open location settings
  Future<bool> openLocationSettings() async {
    return await Geolocator.openLocationSettings();
  }

  /// Open app settings (for permission management)
  Future<bool> openAppSettings() async {
    return await Geolocator.openAppSettings();
  }
}

