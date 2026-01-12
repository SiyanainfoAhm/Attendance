import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/attendance_log.dart';

class OfflineService {
  static final OfflineService _instance = OfflineService._internal();
  factory OfflineService() => _instance;
  OfflineService._internal();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'attendance_offline.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE pending_logs (
            id TEXT PRIMARY KEY,
            user_id TEXT NOT NULL,
            punch_type TEXT NOT NULL,
            time_utc TEXT NOT NULL,
            lat REAL,
            lng REAL,
            accuracy_m REAL,
            geo_status TEXT,
            face_status TEXT,
            is_offline INTEGER NOT NULL DEFAULT 1,
            is_mock_location INTEGER NOT NULL DEFAULT 0,
            proof_url TEXT,
            device_id TEXT,
            remarks TEXT,
            created_at TEXT,
            synced INTEGER NOT NULL DEFAULT 0
          )
        ''');
      },
    );
  }

  Future<void> saveLogOffline(AttendanceLog log) async {
    final db = await database;
    await db.insert(
      'pending_logs',
      {
        ...log.toJson(),
        'id': log.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        'synced': 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<AttendanceLog>> getPendingLogs() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'pending_logs',
      where: 'synced = ?',
      whereArgs: [0],
    );

    return List.generate(maps.length, (i) {
      final map = maps[i];
      return AttendanceLog(
        id: map['id'] as String?,
        userId: map['user_id'] as String,
        punchType: map['punch_type'] as String,
        timeUtc: DateTime.parse(map['time_utc'] as String),
        lat: map['lat'] as double?,
        lng: map['lng'] as double?,
        accuracyM: map['accuracy_m'] as double?,
        geoStatus: map['geo_status'] as String?,
        faceStatus: map['face_status'] as String?,
        isOffline: (map['is_offline'] as int) == 1,
        isMockLocation: (map['is_mock_location'] as int) == 1,
        proofUrl: map['proof_url'] as String?,
        deviceId: map['device_id'] as String?,
        remarks: map['remarks'] as String?,
        createdAt: map['created_at'] != null
            ? DateTime.parse(map['created_at'] as String)
            : null,
      );
    });
  }

  Future<void> markAsSynced(String logId) async {
    final db = await database;
    await db.update(
      'pending_logs',
      {'synced': 1},
      where: 'id = ?',
      whereArgs: [logId],
    );
  }

  Future<void> deleteSyncedLogs() async {
    final db = await database;
    await db.delete(
      'pending_logs',
      where: 'synced = ?',
      whereArgs: [1],
    );
  }
}

