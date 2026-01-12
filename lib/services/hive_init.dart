import 'package:hive_flutter/hive_flutter.dart';
import '../models/offline_punch_hive.dart';
import '../models/offline_punch_hive_adapter.dart';

/// Initialize Hive for offline storage
class HiveInit {
  static const String _boxName = 'offline_punches';
  static Box<OfflinePunchHive>? _box;

  /// Initialize Hive
  /// Call this in main() before runApp()
  static Future<void> initialize() async {
    // Initialize Hive for Flutter
    await Hive.initFlutter();

    // Register adapter
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(OfflinePunchHiveAdapter());
    }

    // Open the box
    _box = await Hive.openBox<OfflinePunchHive>(_boxName);
  }

  /// Get the offline punches box
  static Box<OfflinePunchHive> get box {
    if (_box == null) {
      throw Exception(
          'Hive not initialized. Call HiveInit.initialize() first.');
    }
    return _box!;
  }

  /// Check if Hive is initialized
  static bool get isInitialized => _box != null;

  /// Close Hive box
  static Future<void> close() async {
    if (_box != null) {
      await _box!.close();
      _box = null;
    }
  }

  /// Clear all data from box
  static Future<void> clear() async {
    if (_box != null) {
      await _box!.clear();
    }
  }
}

