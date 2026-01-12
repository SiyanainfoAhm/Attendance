/// Model for attendance_sites table
/// Maps to: attendance_sites
class AttendanceSite {
  /// Primary key - UUID
  final String id;

  /// Site name (unique)
  final String name;

  /// Latitude coordinate
  final double lat;

  /// Longitude coordinate
  final double lng;

  /// Geofence radius in meters
  final int radiusM;

  /// Whether the site is currently active
  final bool isActive;

  /// Site creation timestamp
  final DateTime createdAt;

  AttendanceSite({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
    required this.radiusM,
    required this.isActive,
    required this.createdAt,
  });

  /// Create AttendanceSite from JSON map
  /// Handles null safety and type conversions
  factory AttendanceSite.fromJson(Map<String, dynamic> json) {
    return AttendanceSite(
      id: json['id'] as String,
      name: json['name'] as String,
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      radiusM: json['radius_m'] as int,
      isActive: json['is_active'] as bool? ?? true,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  /// Convert AttendanceSite to JSON map
  /// Includes all fields for database operations
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'lat': lat,
      'lng': lng,
      'radius_m': radiusM,
      'is_active': isActive,
      'created_at': createdAt.toIso8601String(),
    };
  }

  /// Create a copy with updated fields
  AttendanceSite copyWith({
    String? id,
    String? name,
    double? lat,
    double? lng,
    int? radiusM,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return AttendanceSite(
      id: id ?? this.id,
      name: name ?? this.name,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      radiusM: radiusM ?? this.radiusM,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() {
    return 'AttendanceSite(id: $id, name: $name, lat: $lat, lng: $lng, radiusM: $radiusM, isActive: $isActive)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AttendanceSite && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

