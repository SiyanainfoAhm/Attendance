import 'package:hive/hive.dart';
import 'offline_punch_hive.dart';

/// Hive TypeAdapter for OfflinePunchHive
class OfflinePunchHiveAdapter extends TypeAdapter<OfflinePunchHive> {
  @override
  final int typeId = 0;

  @override
  OfflinePunchHive read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };

    return OfflinePunchHive(
      id: fields[0] as String,
      userId: fields[1] as String,
      punchType: fields[2] as String,
      timeUtc: DateTime.parse(fields[3] as String),
      lat: fields[4] as double?,
      lng: fields[5] as double?,
      accuracy: fields[6] as double?,
      geoStatus: fields[7] as String?,
      faceStatus: fields[8] as String?,
      isMock: fields[9] as bool? ?? false,
      localImagePath: fields[10] as String?,
      synced: fields[11] as bool? ?? false,
      deviceId: fields[12] as String?,
      remarks: fields[13] as String?,
      createdAt: fields[14] != null
          ? DateTime.parse(fields[14] as String)
          : null,
    );
  }

  @override
  void write(BinaryWriter writer, OfflinePunchHive obj) {
    writer
      ..writeByte(15)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.userId)
      ..writeByte(2)
      ..write(obj.punchType)
      ..writeByte(3)
      ..write(obj.timeUtc.toIso8601String())
      ..writeByte(4)
      ..write(obj.lat)
      ..writeByte(5)
      ..write(obj.lng)
      ..writeByte(6)
      ..write(obj.accuracy)
      ..writeByte(7)
      ..write(obj.geoStatus)
      ..writeByte(8)
      ..write(obj.faceStatus)
      ..writeByte(9)
      ..write(obj.isMock)
      ..writeByte(10)
      ..write(obj.localImagePath)
      ..writeByte(11)
      ..write(obj.synced)
      ..writeByte(12)
      ..write(obj.deviceId)
      ..writeByte(13)
      ..write(obj.remarks)
      ..writeByte(14)
      ..write(obj.createdAt?.toIso8601String());
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OfflinePunchHiveAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

