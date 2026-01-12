import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/supabase_config.dart';

/// Service for admin operations on users (requires service role key)
/// Used for getting user email and other admin operations
class UserAdminService {
  /// Get user email by user ID using Admin API
  /// Returns null if user not found or if service role key is not set
  Future<String?> getUserEmail(String userId) async {
    try {
      final supabaseUrl = SupabaseConfig.supabaseUrl;
      final serviceRoleKey = SupabaseConfig.serviceRoleKey;

      if (supabaseUrl == null || serviceRoleKey == null || serviceRoleKey.isEmpty) {
        print('⚠️ Service role key not set - cannot fetch user email');
        return null;
      }

      // Use Admin API to get user by ID
      final url = Uri.parse('$supabaseUrl/auth/v1/admin/users/$userId');
      
      final response = await http.get(
        url,
        headers: {
          'apikey': serviceRoleKey,
          'Authorization': 'Bearer $serviceRoleKey',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final userData = json.decode(response.body);
        return userData['email'] as String?;
      } else {
        print('❌ Failed to get user email: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('❌ Error getting user email: $e');
      return null;
    }
  }
}

