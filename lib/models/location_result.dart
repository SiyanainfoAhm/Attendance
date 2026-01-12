/// Result model for location operations
class LocationResult {
  /// Latitude coordinate
  final double? lat;

  /// Longitude coordinate
  final double? lng;

  /// GPS accuracy in meters
  final double? accuracyM;

  /// Whether location is from mock provider
  final bool isMock;

  /// Whether location is suspicious (low accuracy, etc.)
  final bool isSuspicious;

  /// Error message if location fetch failed
  final String? error;

  LocationResult({
    this.lat,
    this.lng,
    this.accuracyM,
    this.isMock = false,
    this.isSuspicious = false,
    this.error,
  });

  /// Check if location is valid
  bool get isValid => lat != null && lng != null && error == null;

  /// Check if location has error
  bool get hasError => error != null;

  /// Create success result
  factory LocationResult.success({
    required double lat,
    required double lng,
    required double accuracyM,
    bool isMock = false,
    bool isSuspicious = false,
  }) {
    return LocationResult(
      lat: lat,
      lng: lng,
      accuracyM: accuracyM,
      isMock: isMock,
      isSuspicious: isSuspicious,
    );
  }

  /// Create error result
  factory LocationResult.error(String error) {
    return LocationResult(error: error);
  }

  @override
  String toString() {
    if (hasError) {
      return 'LocationResult(error: $error)';
    }
    return 'LocationResult(lat: $lat, lng: $lng, accuracy: $accuracyM, isMock: $isMock, isSuspicious: $isSuspicious)';
  }
}

