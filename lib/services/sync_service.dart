import 'dart:io';
import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../config/supabase_config.dart';
import '../models/offline_punch_hive.dart';
import '../utils/constants.dart';
import 'offline_punch_store.dart';

/// Service for syncing offline punches to Supabase
class SyncService {
  final OfflinePunchStore _offlineStore = OfflinePunchStore();
  final SupabaseClient _supabase = SupabaseConfig.client;
  final Connectivity _connectivity = Connectivity();

  StreamSubscription<ConnectivityResult>? _connectivitySubscription;
  bool _isSyncing = false;
  bool _isOnline = false;

  /// Whether sync is currently in progress
  bool get isSyncing => _isSyncing;

  /// Whether device is currently online
  bool get isOnline => _isOnline;

  /// Initialize sync service and start listening to connectivity changes
  Future<void> initialize() async {
    try {
      // Check initial connectivity
      final ConnectivityResult connectivityResult = await _connectivity.checkConnectivity();
      _isOnline = connectivityResult != ConnectivityResult.none;

      // Start listening to connectivity changes
      _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
        _onConnectivityChanged,
      );

      // If online, sync immediately (but don't fail if sync fails)
      if (_isOnline) {
        syncAll().catchError((e) {
          print('SyncService: Error during initial sync: $e');
          // Don't throw - just log the error
        });
      }
    } catch (e) {
      print('SyncService: Error during initialization: $e');
      // Don't throw - allow service to continue
    }
  }

  /// Handle connectivity changes
  Future<void> _onConnectivityChanged(ConnectivityResult result) async {
    final wasOnline = _isOnline;
    _isOnline = result != ConnectivityResult.none;

    // If just came online, start syncing
    if (!wasOnline && _isOnline) {
      await syncAll();
    }
  }

  /// Sync all unsynced punches
  /// Returns number of successfully synced punches
  Future<int> syncAll() async {
    if (_isSyncing) {
      return 0; // Already syncing
    }

    if (!_isOnline) {
      return 0; // Not online
    }

    _isSyncing = true;

    try {
      final unsyncedPunches = _offlineStore.getUnsyncedPunches();
      if (unsyncedPunches.isEmpty) {
        return 0;
      }

      int syncedCount = 0;
      final List<String> syncedIds = [];

      for (final punch in unsyncedPunches) {
        try {
          // Skip TRACKING punches - they should not go to attendance_logs
          // TRACKING records are handled separately in attendance_tracking table
          if (punch.punchType == 'TRACKING') {
            // Mark as synced without actually syncing to attendance_logs
            // These are handled by the hours tracker service separately
            syncedIds.add(punch.id);
            syncedCount++;
            continue;
          }
          
          final success = await _syncPunch(punch);
          if (success) {
            syncedIds.add(punch.id);
            syncedCount++;
          }
        } catch (e) {
          // Continue with next punch if one fails
          print('Failed to sync punch ${punch.id}: $e');
        }
      }

      // Mark all successfully synced punches
      if (syncedIds.isNotEmpty) {
        await _offlineStore.markMultipleAsSynced(syncedIds);
      }

      return syncedCount;
    } finally {
      _isSyncing = false;
    }
  }

  /// Sync a single punch
  /// Returns true if successful, false otherwise
  /// Note: TRACKING punches should not be synced here - they go to attendance_tracking table
  Future<bool> _syncPunch(OfflinePunchHive punch) async {
    // Skip TRACKING punches - they should not go to attendance_logs
    if (punch.punchType == 'TRACKING') {
      return false;
    }
    
    try {
      // Step 1: Upload selfie image if exists
      String? proofUrl;
      if (punch.localImagePath != null && punch.localImagePath!.isNotEmpty) {
        proofUrl = await _uploadSelfie(punch.localImagePath!, punch.userId);
        if (proofUrl == null) {
          // If image upload fails, we can still sync the log without image
          // or return false to retry later - your choice
          // For now, we'll continue without image
        }
      }

      // Step 2: Insert row into attendance_logs
      final logData = {
        'user_id': punch.userId,
        'punch_type': punch.punchType,
        'time_utc': punch.timeUtc.toIso8601String(),
        if (punch.lat != null) 'lat': punch.lat,
        if (punch.lng != null) 'lng': punch.lng,
        if (punch.accuracy != null) 'accuracy_m': punch.accuracy,
        if (punch.geoStatus != null) 'geo_status': punch.geoStatus,
        if (punch.faceStatus != null) 'face_status': punch.faceStatus,
        'is_offline': true, // Mark as originally offline
        'is_mock_location': punch.isMock,
        if (proofUrl != null) 'proof_url': proofUrl,
        if (punch.deviceId != null) 'device_id': punch.deviceId,
        if (punch.remarks != null) 'remarks': punch.remarks,
        if (punch.createdAt != null)
          'created_at': punch.createdAt!.toIso8601String(),
      };

      await _supabase.from(AppConstants.tableLogs).insert(logData);

      // Step 3: Mark as synced (will be done in batch after all syncs)
      return true;
    } catch (e) {
      print('Error syncing punch ${punch.id}: $e');
      return false;
    }
  }

  /// Upload selfie image to Supabase Storage
  /// Returns public URL if successful, null otherwise
  Future<String?> _uploadSelfie(String localImagePath, String userId) async {
    try {
      // Check if file exists
      final file = File(localImagePath);
      if (!await file.exists()) {
        print('Selfie file not found: $localImagePath');
        return null;
      }

      // Read file bytes
      final fileBytes = await file.readAsBytes();
      if (fileBytes.isEmpty) {
        print('Selfie file is empty: $localImagePath');
        return null;
      }

      // Generate unique filename
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = '${timestamp}.jpg';
      final filePath = '$userId/$fileName'; // Upload to user's folder

      // Upload to Supabase Storage
      await _supabase.storage
          .from(AppConstants.storageBucket)
          .upload(filePath, file, fileOptions: const FileOptions(
            contentType: 'image/jpeg',
            upsert: false,
          ));

      // Get public URL
      final url = _supabase.storage
          .from(AppConstants.storageBucket)
          .getPublicUrl(filePath);

      return url;
    } catch (e) {
      print('Error uploading selfie: $e');
      return null;
    }
  }

  /// Manually trigger sync
  /// Returns number of successfully synced punches
  Future<int> manualSync() async {
    // Check connectivity first
    final ConnectivityResult connectivityResult = await _connectivity.checkConnectivity();
    final isOnline = connectivityResult != ConnectivityResult.none;

    if (!isOnline) {
      throw Exception('Device is offline. Cannot sync.');
    }

    return await syncAll();
  }

  /// Sync a specific punch by ID
  /// Returns true if successful, false otherwise
  Future<bool> syncPunchById(String punchId) async {
    final punch = _offlineStore.getPunch(punchId);
    if (punch == null) {
      return false;
    }

    if (punch.synced) {
      return true; // Already synced
    }

    // Check connectivity
    final ConnectivityResult connectivityResult = await _connectivity.checkConnectivity();
    final isOnline = connectivityResult != ConnectivityResult.none;

    if (!isOnline) {
      throw Exception('Device is offline. Cannot sync.');
    }

    final success = await _syncPunch(punch);
    if (success) {
      await _offlineStore.markAsSynced(punchId);
    }

    return success;
  }

  /// Get count of unsynced punches
  int getUnsyncedCount() {
    return _offlineStore.getUnsyncedCount();
  }

  /// Get all unsynced punches
  List<OfflinePunchHive> getUnsyncedPunches() {
    return _offlineStore.getUnsyncedPunches();
  }

  /// Clean up synced punches from local storage
  /// Returns number of punches deleted
  Future<int> cleanupSyncedPunches() async {
    return await _offlineStore.deleteSyncedPunches();
  }

  /// Dispose resources
  void dispose() {
    _connectivitySubscription?.cancel();
    _connectivitySubscription = null;
  }
}

