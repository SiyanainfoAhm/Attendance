import 'package:hive_flutter/hive_flutter.dart';
import '../models/offline_punch_hive.dart';
import 'hive_init.dart';

/// Service for managing offline punch queue using Hive
class OfflinePunchStore {
  /// Get the Hive box
  Box<OfflinePunchHive> get _box => HiveInit.box;

  /// Save punch to offline queue
  /// Returns the saved punch ID
  Future<String> savePunch({
    required String userId,
    required String punchType,
    required DateTime timeUtc,
    double? lat,
    double? lng,
    double? accuracy,
    String? geoStatus,
    String? faceStatus,
    bool isMock = false,
    String? localImagePath,
    String? deviceId,
    String? remarks,
  }) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();

    final punch = OfflinePunchHive(
      id: id,
      userId: userId,
      punchType: punchType,
      timeUtc: timeUtc,
      lat: lat,
      lng: lng,
      accuracy: accuracy,
      geoStatus: geoStatus,
      faceStatus: faceStatus,
      isMock: isMock,
      localImagePath: localImagePath,
      synced: false,
      deviceId: deviceId,
      remarks: remarks,
      createdAt: DateTime.now().toUtc(),
    );

    await _box.put(id, punch);
    return id;
  }

  /// Get all unsynced punches
  /// Returns list of OfflinePunchHive objects
  List<OfflinePunchHive> getUnsyncedPunches() {
    return _box.values
        .where((punch) => !punch.synced)
        .toList()
      ..sort((a, b) => b.timeUtc.compareTo(a.timeUtc)); // Newest first
  }

  /// Get all punches (synced and unsynced)
  List<OfflinePunchHive> getAllPunches() {
    return _box.values.toList()
      ..sort((a, b) => b.timeUtc.compareTo(a.timeUtc)); // Newest first
  }

  /// Get punch by ID
  OfflinePunchHive? getPunch(String id) {
    return _box.get(id);
  }

  /// Mark punch as synced
  Future<void> markAsSynced(String id) async {
    final punch = _box.get(id);
    if (punch != null) {
      punch.synced = true;
      await punch.save();
    }
  }

  /// Mark multiple punches as synced
  Future<void> markMultipleAsSynced(List<String> ids) async {
    for (final id in ids) {
      await markAsSynced(id);
    }
  }

  /// Delete synced punches
  /// Returns number of punches deleted
  Future<int> deleteSyncedPunches() async {
    final syncedPunches = _box.values.where((punch) => punch.synced).toList();
    int deletedCount = 0;

    for (final punch in syncedPunches) {
      await punch.delete();
      deletedCount++;
    }

    return deletedCount;
  }

  /// Delete punch by ID
  Future<bool> deletePunch(String id) async {
    final punch = _box.get(id);
    if (punch != null) {
      await punch.delete();
      return true;
    }
    return false;
  }

  /// Delete all punches
  Future<void> deleteAllPunches() async {
    await _box.clear();
  }

  /// Get count of unsynced punches
  int getUnsyncedCount() {
    return _box.values.where((punch) => !punch.synced).length;
  }

  /// Get count of all punches
  int getTotalCount() {
    return _box.length;
  }

  /// Update punch
  Future<void> updatePunch(OfflinePunchHive punch) async {
    await punch.save();
  }

  /// Watch unsynced punches (reactive)
  Stream<List<OfflinePunchHive>> watchUnsyncedPunches() {
    return _box.watch().map((event) => getUnsyncedPunches());
  }

  /// Watch all punches (reactive)
  Stream<List<OfflinePunchHive>> watchAllPunches() {
    return _box.watch().map((event) => getAllPunches());
  }

  /// Get punches by user ID
  List<OfflinePunchHive> getPunchesByUserId(String userId) {
    return _box.values
        .where((punch) => punch.userId == userId)
        .toList()
      ..sort((a, b) => b.timeUtc.compareTo(a.timeUtc));
  }

  /// Get unsynced punches by user ID
  List<OfflinePunchHive> getUnsyncedPunchesByUserId(String userId) {
    return _box.values
        .where((punch) => punch.userId == userId && !punch.synced)
        .toList()
      ..sort((a, b) => b.timeUtc.compareTo(a.timeUtc));
  }

  /// Check if punch exists
  bool punchExists(String id) {
    return _box.containsKey(id);
  }

  /// Get oldest unsynced punch
  OfflinePunchHive? getOldestUnsyncedPunch() {
    final unsynced = getUnsyncedPunches();
    if (unsynced.isEmpty) return null;

    return unsynced.reduce((a, b) =>
        a.timeUtc.isBefore(b.timeUtc) ? a : b);
  }

  /// Get newest unsynced punch
  OfflinePunchHive? getNewestUnsyncedPunch() {
    final unsynced = getUnsyncedPunches();
    if (unsynced.isEmpty) return null;

    return unsynced.reduce((a, b) =>
        a.timeUtc.isAfter(b.timeUtc) ? a : b);
  }
}

