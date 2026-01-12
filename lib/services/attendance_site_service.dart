import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import '../models/attendance_site.dart';
import '../utils/constants.dart';

/// Service for attendance_sites table operations
class AttendanceSiteService {
  final SupabaseClient _supabase = SupabaseConfig.client;

  /// Get site by ID
  /// Returns null if site not found
  Future<AttendanceSite?> getSiteById(String siteId) async {
    try {
      final response = await _supabase
          .from(AppConstants.tableSites)
          .select()
          .eq('id', siteId)
          .maybeSingle();

      if (response == null) {
        return null;
      }

      return AttendanceSite.fromJson(response);
    } catch (e) {
      return null;
    }
  }

  /// Get site assigned to user profile
  /// Returns null if user has no assigned site or site not found
  Future<AttendanceSite?> getSiteByUserId(String userId) async {
    try {
      // First get user's profile to find assigned_site_id
      final profileResponse = await _supabase
          .from(AppConstants.tableProfiles)
          .select('assigned_site_id')
          .eq('user_id', userId)
          .maybeSingle();

      if (profileResponse == null) {
        return null;
      }

      final assignedSiteId = profileResponse['assigned_site_id'] as String?;
      if (assignedSiteId == null) {
        return null;
      }

      // Get the site
      return getSiteById(assignedSiteId);
    } catch (e) {
      return null;
    }
  }

  /// Get user form data (sites and optionally user email) via RPC
  /// This is faster than making separate calls
  /// Returns a map with 'sites' (List) and 'user_email' (String?)
  /// Falls back to getActiveSites() if RPC fails (e.g., network issues)
  Future<Map<String, dynamic>> getUserFormData({String? userId}) async {
    try {
      final params = userId != null ? {'p_user_id': userId} : <String, dynamic>{};
      final response = await _supabase.rpc(
        'attendance_get_user_form_data',
        params: params,
      );

      if (response != null && response is Map<String, dynamic>) {
        return response;
      }
      
      // Fallback to empty result
      return {
        'sites': <dynamic>[],
        'user_email': null,
      };
    } catch (e) {
      print('Error getting user form data via RPC: $e');
      // If RPC fails (e.g., network error, function doesn't exist), 
      // fallback to regular getActiveSites() call
      // Note: user_email will be null in this case
      try {
        final sites = await getActiveSites();
        return {
          'sites': sites.map((site) => site.toJson()).toList(),
          'user_email': null,
        };
      } catch (fallbackError) {
        print('Fallback getActiveSites also failed: $fallbackError');
        return {
          'sites': <dynamic>[],
          'user_email': null,
        };
      }
    }
  }

  /// Get all active sites
  Future<List<AttendanceSite>> getActiveSites() async {
    try {
      final response = await _supabase
          .from(AppConstants.tableSites)
          .select()
          .eq('is_active', true)
          .order('name');

      return (response as List)
          .map((json) => AttendanceSite.fromJson(json))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Get all sites (active and inactive)
  Future<List<AttendanceSite>> getAllSites() async {
    try {
      final response = await _supabase
          .from(AppConstants.tableSites)
          .select()
          .order('name');

      return (response as List)
          .map((json) => AttendanceSite.fromJson(json))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Create a new site
  /// Throws exception on failure
  Future<AttendanceSite> createSite({
    required String name,
    required double lat,
    required double lng,
    int radiusM = 200,
    bool isActive = true,
  }) async {
    final siteData = {
      'name': name,
      'lat': lat,
      'lng': lng,
      'radius_m': radiusM,
      'is_active': isActive,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    };

    final response = await _supabase
        .from(AppConstants.tableSites)
        .insert(siteData)
        .select()
        .single();

    return AttendanceSite.fromJson(response);
  }

  /// Update existing site
  /// Throws exception on failure
  Future<AttendanceSite> updateSite({
    required String siteId,
    String? name,
    double? lat,
    double? lng,
    int? radiusM,
    bool? isActive,
  }) async {
    final updateData = <String, dynamic>{};

    if (name != null) updateData['name'] = name;
    if (lat != null) updateData['lat'] = lat;
    if (lng != null) updateData['lng'] = lng;
    if (radiusM != null) updateData['radius_m'] = radiusM;
    if (isActive != null) updateData['is_active'] = isActive;

    final response = await _supabase
        .from(AppConstants.tableSites)
        .update(updateData)
        .eq('id', siteId)
        .select()
        .single();

    return AttendanceSite.fromJson(response);
  }

  /// Delete site
  Future<void> deleteSite(String siteId) async {
    await _supabase.from(AppConstants.tableSites).delete().eq('id', siteId);
  }
}

