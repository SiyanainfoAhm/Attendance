/// Model for attendance_logs table
/// Maps to: attendance_logs
class AttendanceLog {
  /// Primary key - UUID (nullable for new records)
  final String? id;

  /// User ID - references auth.users(id)
  final String userId;

  /// Punch type: 'IN' or 'OUT'
  final String punchType;

  /// UTC timestamp of the punch
  final DateTime timeUtc;

  /// Latitude coordinate (nullable)
  final double? lat;

  /// Longitude coordinate (nullable)
  final double? lng;

  /// GPS accuracy in meters (nullable)
  final double? accuracyM;

  /// Geofence status: 'inside' or 'outside' (nullable)
  final String? geoStatus;

  /// Face verification status: 'passed', 'failed', or 'skipped' (nullable)
  final String? faceStatus;

  /// Whether this log was created offline
  final bool isOffline;

  /// Whether mock location was detected
  final bool isMockLocation;

  /// URL to proof image (nullable)
  final String? proofUrl;

  /// Device identifier (nullable)
  final String? deviceId;

  /// Optional remarks (nullable)
  final String? remarks;

  /// Record creation timestamp (nullable)
  final DateTime? createdAt;

  AttendanceLog({
    this.id,
    required this.userId,
    required this.punchType,
    required this.timeUtc,
    this.lat,
    this.lng,
    this.accuracyM,
    this.geoStatus,
    this.faceStatus,
    this.isOffline = false,
    this.isMockLocation = false,
    this.proofUrl,
    this.deviceId,
    this.remarks,
    this.createdAt,
  });

  /// Create AttendanceLog from JSON map
  /// Handles null safety and type conversions
  factory AttendanceLog.fromJson(Map<String, dynamic> json) {
    return AttendanceLog(
      id: json['id'] as String?,
      userId: json['user_id'] as String,
      punchType: json['punch_type'] as String,
      timeUtc: DateTime.parse(json['time_utc'] as String),
      lat: json['lat'] != null ? (json['lat'] as num).toDouble() : null,
      lng: json['lng'] != null ? (json['lng'] as num).toDouble() : null,
      accuracyM: json['accuracy_m'] != null
          ? (json['accuracy_m'] as num).toDouble()
          : null,
      geoStatus: json['geo_status'] as String?,
      faceStatus: json['face_status'] as String?,
      isOffline: json['is_offline'] as bool? ?? false,
      isMockLocation: json['is_mock_location'] as bool? ?? false,
      proofUrl: json['proof_url'] as String?,
      deviceId: json['device_id'] as String?,
      remarks: json['remarks'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  /// Convert AttendanceLog to JSON map
  /// Includes all fields for database operations
  /// Omits null values for optional fields
  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'user_id': userId,
      'punch_type': punchType,
      'time_utc': timeUtc.toIso8601String(),
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
      if (accuracyM != null) 'accuracy_m': accuracyM,
      if (geoStatus != null) 'geo_status': geoStatus,
      if (faceStatus != null) 'face_status': faceStatus,
      'is_offline': isOffline,
      'is_mock_location': isMockLocation,
      if (proofUrl != null) 'proof_url': proofUrl,
      if (deviceId != null) 'device_id': deviceId,
      if (remarks != null) 'remarks': remarks,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
    };
  }

  /// Create a copy with updated fields
  AttendanceLog copyWith({
    String? id,
    String? userId,
    String? punchType,
    DateTime? timeUtc,
    double? lat,
    double? lng,
    double? accuracyM,
    String? geoStatus,
    String? faceStatus,
    bool? isOffline,
    bool? isMockLocation,
    String? proofUrl,
    String? deviceId,
    String? remarks,
    DateTime? createdAt,
  }) {
    return AttendanceLog(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      punchType: punchType ?? this.punchType,
      timeUtc: timeUtc ?? this.timeUtc,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      accuracyM: accuracyM ?? this.accuracyM,
      geoStatus: geoStatus ?? this.geoStatus,
      faceStatus: faceStatus ?? this.faceStatus,
      isOffline: isOffline ?? this.isOffline,
      isMockLocation: isMockLocation ?? this.isMockLocation,
      proofUrl: proofUrl ?? this.proofUrl,
      deviceId: deviceId ?? this.deviceId,
      remarks: remarks ?? this.remarks,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Check if this is a clock-in
  bool get isClockIn => punchType == 'IN';

  /// Check if this is a clock-out
  bool get isClockOut => punchType == 'OUT';

  /// Check if location is inside geofence
  bool get isInsideGeofence => geoStatus == 'inside';

  /// Check if face verification passed
  bool get isFaceVerified => faceStatus == 'passed';

  @override
  String toString() {
    return 'AttendanceLog(id: $id, userId: $userId, punchType: $punchType, timeUtc: $timeUtc, isOffline: $isOffline, isMockLocation: $isMockLocation)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AttendanceLog && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
