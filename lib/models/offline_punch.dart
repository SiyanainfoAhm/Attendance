import 'attendance_log.dart';

/// Model for local offline queue (pending_logs table in SQLite)
/// Maps to: pending_logs (local SQLite table)
class OfflinePunch {
  /// Primary key - local ID (TEXT)
  final String id;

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

  /// Whether this log was created offline (always true for offline queue)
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

  /// Sync status - whether this has been synced to server
  final bool synced;

  OfflinePunch({
    required this.id,
    required this.userId,
    required this.punchType,
    required this.timeUtc,
    this.lat,
    this.lng,
    this.accuracyM,
    this.geoStatus,
    this.faceStatus,
    this.isOffline = true,
    this.isMockLocation = false,
    this.proofUrl,
    this.deviceId,
    this.remarks,
    this.createdAt,
    this.synced = false,
  });

  /// Create OfflinePunch from JSON map (from SQLite)
  /// Handles null safety and type conversions
  /// Converts SQLite INTEGER booleans (0/1) to Dart bool
  factory OfflinePunch.fromJson(Map<String, dynamic> json) {
    return OfflinePunch(
      id: json['id'] as String,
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
      isOffline: (json['is_offline'] as int? ?? 1) == 1,
      isMockLocation: (json['is_mock_location'] as int? ?? 0) == 1,
      proofUrl: json['proof_url'] as String?,
      deviceId: json['device_id'] as String?,
      remarks: json['remarks'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      synced: (json['synced'] as int? ?? 0) == 1,
    );
  }

  /// Convert OfflinePunch to JSON map (for SQLite)
  /// Converts Dart bool to SQLite INTEGER (0/1)
  /// Includes all fields for database operations
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'punch_type': punchType,
      'time_utc': timeUtc.toIso8601String(),
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
      if (accuracyM != null) 'accuracy_m': accuracyM,
      if (geoStatus != null) 'geo_status': geoStatus,
      if (faceStatus != null) 'face_status': faceStatus,
      'is_offline': isOffline ? 1 : 0,
      'is_mock_location': isMockLocation ? 1 : 0,
      if (proofUrl != null) 'proof_url': proofUrl,
      if (deviceId != null) 'device_id': deviceId,
      if (remarks != null) 'remarks': remarks,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      'synced': synced ? 1 : 0,
    };
  }

  /// Convert OfflinePunch to AttendanceLog for server sync
  /// Removes local-only fields (id, synced)
  AttendanceLog toAttendanceLog() {
    return AttendanceLog(
      id: null, // Server will generate new ID
      userId: userId,
      punchType: punchType,
      timeUtc: timeUtc,
      lat: lat,
      lng: lng,
      accuracyM: accuracyM,
      geoStatus: geoStatus,
      faceStatus: faceStatus,
      isOffline: isOffline,
      isMockLocation: isMockLocation,
      proofUrl: proofUrl,
      deviceId: deviceId,
      remarks: remarks,
      createdAt: createdAt,
    );
  }

  /// Create OfflinePunch from AttendanceLog
  /// Generates local ID if not provided
  factory OfflinePunch.fromAttendanceLog(
    AttendanceLog log, {
    String? localId,
  }) {
    return OfflinePunch(
      id: localId ?? DateTime.now().millisecondsSinceEpoch.toString(),
      userId: log.userId,
      punchType: log.punchType,
      timeUtc: log.timeUtc,
      lat: log.lat,
      lng: log.lng,
      accuracyM: log.accuracyM,
      geoStatus: log.geoStatus,
      faceStatus: log.faceStatus,
      isOffline: log.isOffline,
      isMockLocation: log.isMockLocation,
      proofUrl: log.proofUrl,
      deviceId: log.deviceId,
      remarks: log.remarks,
      createdAt: log.createdAt,
      synced: false,
    );
  }

  /// Create a copy with updated fields
  OfflinePunch copyWith({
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
    bool? synced,
  }) {
    return OfflinePunch(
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
      synced: synced ?? this.synced,
    );
  }

  /// Mark as synced
  OfflinePunch markAsSynced() {
    return copyWith(synced: true);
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
    return 'OfflinePunch(id: $id, userId: $userId, punchType: $punchType, timeUtc: $timeUtc, synced: $synced)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OfflinePunch && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

