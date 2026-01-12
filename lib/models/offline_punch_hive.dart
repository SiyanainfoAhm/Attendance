import 'package:hive/hive.dart';

/// Hive model for offline punch storage
class OfflinePunchHive extends HiveObject {
  String id;
  String userId;
  String punchType; // 'IN' or 'OUT'
  DateTime timeUtc;
  double? lat;
  double? lng;
  double? accuracy;
  String? geoStatus; // 'inside' or 'outside'
  String? faceStatus; // 'passed', 'failed', 'skipped'
  bool isMock;
  String? localImagePath;
  bool synced;
  String? deviceId;
  String? remarks;
  DateTime? createdAt;

  OfflinePunchHive({
    required this.id,
    required this.userId,
    required this.punchType,
    required this.timeUtc,
    this.lat,
    this.lng,
    this.accuracy,
    this.geoStatus,
    this.faceStatus,
    this.isMock = false,
    this.localImagePath,
    this.synced = false,
    this.deviceId,
    this.remarks,
    this.createdAt,
  });

  /// Create from map
  factory OfflinePunchHive.fromMap(Map<String, dynamic> map) {
    return OfflinePunchHive(
      id: map['id'] as String,
      userId: map['userId'] as String,
      punchType: map['punchType'] as String,
      timeUtc: DateTime.parse(map['timeUtc'] as String),
      lat: map['lat'] as double?,
      lng: map['lng'] as double?,
      accuracy: map['accuracy'] as double?,
      geoStatus: map['geoStatus'] as String?,
      faceStatus: map['faceStatus'] as String?,
      isMock: map['isMock'] as bool? ?? false,
      localImagePath: map['localImagePath'] as String?,
      synced: map['synced'] as bool? ?? false,
      deviceId: map['deviceId'] as String?,
      remarks: map['remarks'] as String?,
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'] as String)
          : null,
    );
  }

  /// Convert to map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'punchType': punchType,
      'timeUtc': timeUtc.toIso8601String(),
      'lat': lat,
      'lng': lng,
      'accuracy': accuracy,
      'geoStatus': geoStatus,
      'faceStatus': faceStatus,
      'isMock': isMock,
      'localImagePath': localImagePath,
      'synced': synced,
      'deviceId': deviceId,
      'remarks': remarks,
      'createdAt': createdAt?.toIso8601String(),
    };
  }

  /// Copy with method
  OfflinePunchHive copyWith({
    String? id,
    String? userId,
    String? punchType,
    DateTime? timeUtc,
    double? lat,
    double? lng,
    double? accuracy,
    String? geoStatus,
    String? faceStatus,
    bool? isMock,
    String? localImagePath,
    bool? synced,
    String? deviceId,
    String? remarks,
    DateTime? createdAt,
  }) {
    return OfflinePunchHive(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      punchType: punchType ?? this.punchType,
      timeUtc: timeUtc ?? this.timeUtc,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      accuracy: accuracy ?? this.accuracy,
      geoStatus: geoStatus ?? this.geoStatus,
      faceStatus: faceStatus ?? this.faceStatus,
      isMock: isMock ?? this.isMock,
      localImagePath: localImagePath ?? this.localImagePath,
      synced: synced ?? this.synced,
      deviceId: deviceId ?? this.deviceId,
      remarks: remarks ?? this.remarks,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

