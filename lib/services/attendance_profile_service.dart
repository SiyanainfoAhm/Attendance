import '../config/supabase_config.dart';
import '../models/attendance_profile.dart';
import '../utils/constants.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Service for attendance_profiles table operations
class AttendanceProfileService {
  final SupabaseClient _supabase = SupabaseConfig.client;

  /// Get profile by user ID
  /// Returns null if profile not found
  Future<AttendanceProfile?> getProfileByUserId(String userId) async {
    try {
      final response = await _supabase
          .from(AppConstants.tableProfiles)
          .select()
          .eq('user_id', userId)
          .maybeSingle();

      if (response == null) {
        return null;
      }

      return AttendanceProfile.fromJson(response);
    } catch (e) {
      return null;
    }
  }

  /// Get current user's profile
  /// Returns null if not authenticated or profile not found
  Future<AttendanceProfile?> getCurrentUserProfile() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      return null;
    }

    return getProfileByUserId(userId);
  }

  /// Create a new profile
  /// Throws exception on failure
  Future<AttendanceProfile> createProfile({
    required String userId,
    required String name,
    required String role,
    String? assignedSiteId,
    bool isActive = true,
  }) async {
    final now = DateTime.now().toUtc();

    final profileData = {
      'user_id': userId,
      'name': name,
      'role': role,
      'is_active': isActive,
      if (assignedSiteId != null) 'assigned_site_id': assignedSiteId,
      'created_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
    };

    final response = await _supabase
        .from(AppConstants.tableProfiles)
        .insert(profileData)
        .select()
        .single();

    return AttendanceProfile.fromJson(response);
  }

  /// Update existing profile
  /// Throws exception on failure
  Future<AttendanceProfile> updateProfile({
    required String userId,
    String? name,
    String? role,
    String? assignedSiteId,
    bool? isActive,
  }) async {
    final updateData = <String, dynamic>{
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };

    if (name != null) updateData['name'] = name;
    if (role != null) updateData['role'] = role;
    if (isActive != null) updateData['is_active'] = isActive;
    if (assignedSiteId != null) {
      updateData['assigned_site_id'] = assignedSiteId;
    } else if (assignedSiteId == null && updateData.containsKey('assigned_site_id')) {
      // Allow clearing assigned site
      updateData['assigned_site_id'] = null;
    }

    final response = await _supabase
        .from(AppConstants.tableProfiles)
        .update(updateData)
        .eq('user_id', userId)
        .select()
        .single();

    return AttendanceProfile.fromJson(response);
  }

  /// Check if profile exists for user
  Future<bool> profileExists(String userId) async {
    try {
      final response = await _supabase
          .from(AppConstants.tableProfiles)
          .select('user_id')
          .eq('user_id', userId)
          .maybeSingle();

      return response != null;
    } catch (e) {
      return false;
    }
  }

  /// Delete profile (cascade delete from auth.users)
  Future<void> deleteProfile(String userId) async {
    await _supabase
        .from(AppConstants.tableProfiles)
        .delete()
        .eq('user_id', userId);
  }

  /// Get users by site ID
  /// Returns list of profiles assigned to the site
  Future<List<AttendanceProfile>> getUsersBySiteId(String siteId) async {
    try {
      final response = await _supabase
          .from(AppConstants.tableProfiles)
          .select()
          .eq('assigned_site_id', siteId)
          .order('name');

      return (response as List)
          .map((json) => AttendanceProfile.fromJson(json))
          .toList();
    } catch (e) {
      return [];
    }
  }
}

