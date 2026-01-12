import 'package:geolocator/geolocator.dart';
import 'dart:math' as math;

class GpsService {
  Future<bool> checkLocationPermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return false;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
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

  Future<Position?> getCurrentPosition() async {
    try {
      bool hasPermission = await checkLocationPermission();
      if (!hasPermission) {
        return null;
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );

      return position;
    } catch (e) {
      return null;
    }
  }

  bool isMockLocation(Position position) {
    // Best-effort detection: check accuracy and source
    // Very high accuracy or missing accuracy might indicate mock
    if (position.accuracy > 100) {
      return true; // Suspiciously low accuracy
    }

    // Check if position is from mock provider (Android)
    if (position.isMocked != null && position.isMocked == true) {
      return true;
    }

    return false;
  }

  double calculateDistance(
      double lat1, double lon1, double lat2, double lon2) {
    return Geolocator.distanceBetween(lat1, lon1, lat2, lon2);
  }

  bool isInsideGeofence(
      double userLat, double userLng, double siteLat, double siteLng, int radiusM) {
    double distance = calculateDistance(userLat, userLng, siteLat, siteLng);
    return distance <= radiusM;
  }
}

