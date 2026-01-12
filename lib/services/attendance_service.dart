import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import '../models/punch_result.dart';
import '../models/attendance_profile.dart';
import '../models/attendance_site.dart';
import '../models/location_result.dart';
import '../utils/constants.dart';
import 'app_state.dart';
import 'attendance_profile_service.dart';
import 'attendance_site_service.dart';
import 'location_service.dart';
import 'selfie_service.dart';
import 'face_service.dart';
import 'offline_punch_store.dart';
import 'sync_service.dart';

/// Service for handling check in/out attendance operations
class AttendanceService {
  final AppState _appState;
  final AttendanceProfileService _profileService = AttendanceProfileService();
  final AttendanceSiteService _siteService = AttendanceSiteService();
  final LocationService _locationService = LocationService();
  final SelfieService _selfieService = SelfieService();
  final FaceService _faceService = FaceService();
  final OfflinePunchStore _offlineStore = OfflinePunchStore();
  final SyncService _syncService = SyncService();
  final SupabaseClient _supabase = SupabaseConfig.client;
  final Connectivity _connectivity = Connectivity();

  AttendanceService(this._appState);

  /// Check In or Check Out
  /// 
  /// [punchType] - 'IN' or 'OUT'
  /// [remarks] - Optional remarks
  /// [selfiePath] - Optional selfie path (if already captured). If not provided, will capture new one.
  /// 
  /// Returns PunchResult with success status and message
  Future<PunchResult> punch({
    required String punchType,
    String? remarks,
    String? selfiePath,
  }) async {
    try {
      // Step 1: Load attendance_profile + attendance_site
      final profileResult = await _loadProfileAndSite();
      if (!profileResult.success) {
        return PunchResult.error(message: profileResult.error ?? 'Failed to load profile');
      }

      final profile = profileResult.profile!;
      final site = profileResult.site;

      // Step 2: Get GPS + geo-fence check
      final locationResult = await _locationService.getCurrentLocation();
      if (!locationResult.isValid) {
        return PunchResult.error(
          message: 'Failed to get location',
          error: locationResult.error,
        );
      }

      // Check fake GPS
      if (locationResult.isMock) {
        return PunchResult.error(
          message: 'Mock location detected. Please disable mock location apps.',
        );
      }

      // Check geo-fence if site is assigned
      String? geoStatus;
      if (site != null) {
        final isInside = _locationService.isInsideGeofence(
          userLat: locationResult.lat!,
          userLng: locationResult.lng!,
          site: site,
        );
        geoStatus = isInside ? AppConstants.geoInside : AppConstants.geoOutside;

        // Warn if outside geofence but allow punch
        if (!isInside) {
          // You can make this stricter by returning error if needed
        }
      }

      // Step 3: Capture selfie (only if not provided)
      String? finalSelfiePath = selfiePath;
      if (finalSelfiePath == null || finalSelfiePath.isEmpty) {
        finalSelfiePath = await _selfieService.captureSelfie();
        if (finalSelfiePath == null) {
        return PunchResult.error(
          message: 'Selfie capture cancelled or failed',
        );
        }
      }

      // Step 4: Face detection check
      final faceResult = await _faceService.detectFaceFromFile(finalSelfiePath);
      if (!faceResult.isSuccess) {
        return PunchResult.error(
          message: 'Face detection failed',
          error: faceResult.error,
        );
      }

      if (!faceResult.hasFace) {
        return PunchResult.error(
          message: 'No face detected in selfie. Please try again.',
        );
      }

      // Step 5: Fake GPS check (already done above)
      // locationResult.isMock is already checked

      // Step 6 & 7: Check connectivity and save/upload
      final ConnectivityResult connectivityResult = await _connectivity.checkConnectivity();
      final isOnline = connectivityResult != ConnectivityResult.none;

      // Get device ID
      final deviceId = await _getDeviceId();

      if (isOnline) {
        // Online: Upload selfie + insert attendance_logs
        return await _punchOnline(
          userId: profile.userId,
          punchType: punchType,
          locationResult: locationResult,
          geoStatus: geoStatus,
          faceStatus: faceResult.hasFace
              ? AppConstants.facePassed
              : AppConstants.faceFailed,
          isMock: locationResult.isMock,
          selfiePath: finalSelfiePath,
          deviceId: deviceId,
          remarks: remarks,
        );
      } else {
        // Offline: Save locally
        return await _punchOffline(
          userId: profile.userId,
          punchType: punchType,
          locationResult: locationResult,
          geoStatus: geoStatus,
          faceStatus: faceResult.hasFace
              ? AppConstants.facePassed
              : AppConstants.faceFailed,
          isMock: locationResult.isMock,
          selfiePath: finalSelfiePath,
          deviceId: deviceId,
          remarks: remarks,
        );
      }
    } catch (e) {
      return PunchResult.error(
        message: 'Failed to process punch',
        error: e.toString(),
      );
    }
  }

  /// Load profile and site
  Future<_ProfileSiteResult> _loadProfileAndSite() async {
    final userId = _appState.userId;
    if (userId == null) {
      return _ProfileSiteResult.error('User not authenticated');
    }

    final profile = await _profileService.getProfileByUserId(userId);
    if (profile == null) {
      return _ProfileSiteResult.error('Profile not found');
    }

    AttendanceSite? site;
    if (profile.assignedSiteId != null) {
      site = await _siteService.getSiteById(profile.assignedSiteId!);
    }

    return _ProfileSiteResult.success(profile: profile, site: site);
  }

  /// Punch online - upload selfie and insert log
  Future<PunchResult> _punchOnline({
    required String userId,
    required String punchType,
    required LocationResult locationResult,
    String? geoStatus,
    required String faceStatus,
    required bool isMock,
    required String selfiePath,
    String? deviceId,
    String? remarks,
  }) async {
    try {
      // Upload selfie
      String? proofUrl;
      try {
        proofUrl = await _uploadSelfie(selfiePath, userId);
      } catch (e) {
        // Continue even if selfie upload fails
        print('Selfie upload failed: $e');
      }

      // Insert attendance log
      final logData = {
        'user_id': userId,
        'punch_type': punchType,
        'time_utc': DateTime.now().toUtc().toIso8601String(),
        'lat': locationResult.lat,
        'lng': locationResult.lng,
        'accuracy_m': locationResult.accuracyM,
        if (geoStatus != null) 'geo_status': geoStatus,
        'face_status': faceStatus,
        'is_offline': false,
        'is_mock_location': isMock,
        if (proofUrl != null) 'proof_url': proofUrl,
        if (deviceId != null) 'device_id': deviceId,
        if (remarks != null) 'remarks': remarks,
      };

      await _supabase.from(AppConstants.tableLogs).insert(logData);

      return PunchResult.success(
        message: 'Successfully checked ${punchType == 'IN' ? 'in' : 'out'}',
      );
    } catch (e) {
      // If online upload fails, save offline as fallback
      return await _punchOffline(
        userId: userId,
        punchType: punchType,
        locationResult: locationResult,
        geoStatus: geoStatus,
        faceStatus: faceStatus,
        isMock: isMock,
        selfiePath: selfiePath,
        deviceId: deviceId,
        remarks: remarks,
      );
    }
  }

  /// Punch offline - save locally
  Future<PunchResult> _punchOffline({
    required String userId,
    required String punchType,
    required LocationResult locationResult,
    String? geoStatus,
    required String faceStatus,
    required bool isMock,
    required String selfiePath,
    String? deviceId,
    String? remarks,
  }) async {
    try {
      final punchId = await _offlineStore.savePunch(
        userId: userId,
        punchType: punchType,
        timeUtc: DateTime.now().toUtc(),
        lat: locationResult.lat,
        lng: locationResult.lng,
        accuracy: locationResult.accuracyM,
        geoStatus: geoStatus,
        faceStatus: faceStatus,
        isMock: isMock,
        localImagePath: selfiePath,
        deviceId: deviceId,
        remarks: remarks,
      );

      return PunchResult.success(
        message: 'Punch saved offline. Will sync when online.',
        savedOffline: true,
        punchId: punchId,
      );
    } catch (e) {
      return PunchResult.error(
        message: 'Failed to save punch offline',
        error: e.toString(),
      );
    }
  }

  /// Upload selfie to Supabase Storage
  Future<String?> _uploadSelfie(String localImagePath, String userId) async {
    try {
      final file = File(localImagePath);
      if (!await file.exists()) {
        return null;
      }

      final fileBytes = await file.readAsBytes();
      if (fileBytes.isEmpty) {
        return null;
      }

      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = '${timestamp}.jpg';
      final filePath = '$userId/$fileName'; // Upload to user's folder

      await _supabase.storage
          .from(AppConstants.storageBucket)
          .upload(filePath, file, fileOptions: const FileOptions(
            contentType: 'image/jpeg',
            upsert: false,
          ));

      final url = _supabase.storage
          .from(AppConstants.storageBucket)
          .getPublicUrl(filePath);

      return url;
    } catch (e) {
      print('Error uploading selfie: $e');
      return null;
    }
  }

  /// Get device ID
  Future<String?> _getDeviceId() async {
    try {
      final deviceInfo = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final androidInfo = await deviceInfo.androidInfo;
        return androidInfo.id;
      } else if (Platform.isIOS) {
        final iosInfo = await deviceInfo.iosInfo;
        return iosInfo.identifierForVendor;
      }
      return null;
    } catch (e) {
      return null;
    }
  }
}

/// Helper class for profile and site loading result
class _ProfileSiteResult {
  final bool success;
  final String? error;
  final AttendanceProfile? profile;
  final AttendanceSite? site;

  _ProfileSiteResult._({
    required this.success,
    this.error,
    this.profile,
    this.site,
  });

  factory _ProfileSiteResult.success({
    required AttendanceProfile profile,
    AttendanceSite? site,
  }) {
    return _ProfileSiteResult._(
      success: true,
      profile: profile,
      site: site,
    );
  }

  factory _ProfileSiteResult.error(String error) {
    return _ProfileSiteResult._(
      success: false,
      error: error,
    );
  }
}
