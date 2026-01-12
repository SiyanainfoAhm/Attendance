import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';

/// Authentication service for Supabase auth operations
class AuthService {
  final SupabaseClient _supabase = SupabaseConfig.client;

  /// Get current authenticated user
  User? get currentUser => _supabase.auth.currentUser;

  /// Get current user ID
  String? get currentUserId => _supabase.auth.currentUser?.id;

  /// Stream of auth state changes
  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;

  /// Check if user is authenticated
  bool get isAuthenticated => currentUser != null;

  /// Sign in with email and password
  /// Returns the authenticated User on success
  /// Throws exception on failure with user-friendly error message
  Future<User> signInWithEmail(String email, String password) async {
    try {
      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (response.user == null) {
        throw Exception('Failed to sign in: User is null');
      }

      if (response.session == null) {
        throw Exception('Sign in failed: No session created. Please check if email is confirmed.');
      }

      print('Sign in successful. User ID: ${response.user!.id}');
      return response.user!;
    } on AuthException catch (e) {
      // Supabase AuthException provides specific error messages
      print('Sign in AuthException: ${e.message}');
      
      // Re-throw with user-friendly message
      String userMessage;
      final message = e.message.toLowerCase();
      
      if (message.contains('invalid login credentials') ||
          message.contains('invalid credentials') ||
          message.contains('email or password is incorrect')) {
        userMessage = 'Wrong password. Please check your password and try again.';
      } else if (message.contains('user not found') ||
                 message.contains('email not found')) {
        userMessage = 'Account does not exist. Please check your email address or sign up for a new account.';
      } else if (message.contains('email not confirmed') ||
                 message.contains('email not verified')) {
        userMessage = 'Please confirm your email address before signing in. Check your inbox for the confirmation link.';
      } else {
        userMessage = e.message;
      }
      
      throw Exception(userMessage);
    } catch (e) {
      print('Sign in error: $e');
      rethrow;
    }
  }

  /// Sign up with email and password
  /// Returns the authenticated User on success
  /// Throws exception on failure
  Future<User> signUpWithEmail(
    String email,
    String password,
  ) async {
    try {
      final response = await _supabase.auth.signUp(
        email: email,
        password: password,
        emailRedirectTo: null, // No redirect URL needed for mobile
      );

      // Check if user was created (even if email confirmation is required)
      if (response.user == null) {
        throw Exception('Failed to sign up: User is null');
      }

      // Note: If email confirmation is enabled in Supabase, 
      // response.session will be null until email is confirmed
      // But response.user will still be available
      print('Sign up successful. User ID: ${response.user!.id}');
      print('Session: ${response.session != null ? "Active" : "Requires email confirmation"}');

      return response.user!;
    } catch (e) {
      print('Sign up error: $e');
      rethrow;
    }
  }

  /// Sign out current user
  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }

  /// Get current session
  Session? get currentSession => _supabase.auth.currentSession;

  /// Refresh current session
  Future<Session?> refreshSession() async {
    try {
      final response = await _supabase.auth.refreshSession();
      return response.session;
    } catch (e) {
      return null;
    }
  }

  /// Check if email exists in the system
  /// Returns true if email exists, false otherwise
  Future<bool> checkEmailExists(String email) async {
    try {
      final supabaseUrl = SupabaseConfig.supabaseUrl;
      final serviceRoleKey = SupabaseConfig.serviceRoleKey;

      // If we have service role key, use Admin API
      if (serviceRoleKey != null && serviceRoleKey.isNotEmpty && supabaseUrl != null) {
        return await _checkEmailViaAdminAPI(email, supabaseUrl, serviceRoleKey);
      }

      // Fallback: Use a workaround by attempting password reset
      // Note: Supabase doesn't reveal if email exists for security
      // For demo purposes, we'll use a simpler check
      try {
        // Try to use resetPasswordForEmail - it won't error if email doesn't exist
        // but we can't reliably determine existence this way
        // For demo, we'll assume email exists if no explicit error
        await _supabase.auth.resetPasswordForEmail(
          email,
          redirectTo: null,
        );
        // If no exception, assume email might exist
        // Note: This is not reliable but works for demo
        return true;
      } catch (e) {
        final errorStr = e.toString().toLowerCase();
        if (errorStr.contains('user not found') || 
            errorStr.contains('email not found') ||
            errorStr.contains('invalid email')) {
          return false;
        }
        // Other errors might mean email exists but reset failed for other reasons
        return true;
      }
    } catch (e) {
      print('Error checking email: $e');
      // For demo, assume email exists to allow flow to continue
      return true;
    }
  }

  /// Check email via Admin API (requires service role key)
  Future<bool> _checkEmailViaAdminAPI(
    String email,
    String supabaseUrl,
    String serviceRoleKey,
  ) async {
    try {
      print('🔍 Checking email existence: $email');
      
      // Use Admin API to get user by email
      // Note: Admin API supports pagination, so we'll fetch with a reasonable page size
      final url = Uri.parse('$supabaseUrl/auth/v1/admin/users').replace(
        queryParameters: {'page': '1', 'per_page': '1000'},
      );
      
      print('📡 Calling Admin API: ${url.toString()}');
      
      final response = await http.get(
        url,
        headers: {
          'apikey': serviceRoleKey,
          'Authorization': 'Bearer $serviceRoleKey',
          'Content-Type': 'application/json',
        },
      );

      print('📥 Response status: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        
        // Supabase Admin API returns users in different formats depending on version
        List users;
        if (responseData is List) {
          users = responseData;
        } else if (responseData is Map && responseData.containsKey('users')) {
          users = responseData['users'] as List;
        } else if (responseData is Map && responseData.containsKey('data')) {
          users = responseData['data'] as List;
        } else {
          print('⚠️ Unexpected response format: ${responseData.runtimeType}');
          print('📥 Response body: ${response.body.substring(0, response.body.length > 500 ? 500 : response.body.length)}');
          users = [];
        }
        
        print('👥 Found ${users.length} users in response');
        
        // Search for the email in the users list
        final found = users.any((user) {
          final userEmail = (user['email'] as String?);
          if (userEmail != null) {
            final matches = userEmail.toLowerCase() == email.toLowerCase();
            if (matches) {
              print('✅ Found matching user: ${user['id']} with email: $userEmail');
            }
            return matches;
          }
          return false;
        });
        
        if (!found) {
          print('❌ Email not found in ${users.length} users');
          // Print first few emails for debugging
          if (users.isNotEmpty) {
            print('📧 Sample emails in system:');
            for (var i = 0; i < (users.length > 5 ? 5 : users.length); i++) {
              final u = users[i];
              print('   - ${u['email'] ?? 'null'}');
            }
          }
        }
        
        return found;
      } else {
        print('❌ Admin API returned error: ${response.statusCode}');
        print('📥 Response body: ${response.body}');
        return false;
      }
    } catch (e) {
      print('❌ Error in admin API check: $e');
      print('Stack trace: ${StackTrace.current}');
      return false;
    }
  }

  /// Reset password using Admin API
  /// Returns true if successful, false otherwise
  Future<bool> resetPassword(String email, String newPassword) async {
    try {
      final supabaseUrl = SupabaseConfig.supabaseUrl;
      final serviceRoleKey = SupabaseConfig.serviceRoleKey;

      print('🔐 Password reset attempt for: $email');
      print('📍 Supabase URL: ${supabaseUrl != null ? "Set" : "Not set"}');
      print('🔑 Service Role Key from config: ${SupabaseConfig.serviceRoleKey != null ? "Exists" : "Null"}');
      print('🔑 Service Role Key length: ${serviceRoleKey?.length ?? 0}');
      print('🔑 Service Role Key: ${serviceRoleKey != null && serviceRoleKey.isNotEmpty ? "Set (${serviceRoleKey.substring(0, 20)}...)" : "Not set"}');

      if (supabaseUrl == null) {
        throw Exception('Supabase URL not configured');
      }

      // If we have service role key, use Admin API
      if (serviceRoleKey != null && serviceRoleKey.isNotEmpty) {
        print('✅ Using Admin API for password reset');
        return await _resetPasswordViaAdminAPI(email, newPassword, supabaseUrl, serviceRoleKey);
      }

      // Fallback: Try to use a database function (if available)
      // This requires a database function to be created in Supabase
      try {
        final response = await _supabase.rpc('reset_user_password', params: {
          'user_email': email,
          'new_password': newPassword,
          'passkey': '1111', // Demo passkey
        });
        
        if (response == true) {
          return true;
        }
      } catch (e) {
        print('Database function not available: $e');
      }

      // If database function doesn't work, try direct sign-in and update
      // This is a workaround for demo purposes only
      try {
        // Try to sign in with a temporary password to get session
        // Note: This won't work if we don't know the current password
        // For demo, we'll show a helpful message
        throw Exception(
          'Password reset requires service role key. '
          'Please add your SUPABASE_SERVICE_ROLE_KEY in lib/main.dart. '
          'You can find it in Supabase Dashboard → Settings → API → service_role key.'
        );
      } catch (e) {
        rethrow;
      }
    } catch (e) {
      print('Error resetting password: $e');
      rethrow;
    }
  }

  /// Reset password via Admin API
  Future<bool> _resetPasswordViaAdminAPI(
    String email,
    String newPassword,
    String supabaseUrl,
    String serviceRoleKey,
  ) async {
    try {
      print('🔍 Searching for user with email: $email');
      
      // First, get user ID by email using the Admin API
      // Note: The Admin API requires pagination, so we'll use a query parameter
      final listUrl = Uri.parse('$supabaseUrl/auth/v1/admin/users').replace(
        queryParameters: {'page': '1', 'per_page': '1000'},
      );
      
      print('📡 Calling Admin API: ${listUrl.toString()}');
      
      final listResponse = await http.get(
        listUrl,
        headers: {
          'apikey': serviceRoleKey,
          'Authorization': 'Bearer $serviceRoleKey',
          'Content-Type': 'application/json',
        },
      );

      print('📥 Response status: ${listResponse.statusCode}');
      print('📥 Response body: ${listResponse.body.substring(0, listResponse.body.length > 200 ? 200 : listResponse.body.length)}');

      if (listResponse.statusCode != 200) {
        final errorMsg = 'Failed to fetch users: ${listResponse.statusCode} - ${listResponse.body}';
        print('❌ $errorMsg');
        throw Exception(errorMsg);
      }

      final responseData = json.decode(listResponse.body);
      
      // Supabase Admin API returns users in different formats depending on version
      List users;
      if (responseData is List) {
        users = responseData;
      } else if (responseData is Map && responseData.containsKey('users')) {
        users = responseData['users'] as List;
      } else if (responseData is Map && responseData.containsKey('data')) {
        users = responseData['data'] as List;
      } else {
        print('⚠️ Unexpected response format: ${responseData.runtimeType}');
        users = [];
      }
      
      print('👥 Found ${users.length} users');
      
      final user = users.firstWhere(
        (u) {
          final userEmail = (u['email'] as String?)?.toLowerCase();
          final match = userEmail == email.toLowerCase();
          if (match) {
            print('✅ Found matching user: ${u['id']}');
          }
          return match;
        },
        orElse: () => null,
      );

      if (user == null) {
        print('❌ User not found with email: $email');
        throw Exception('User not found');
      }

      final userId = user['id'] as String;
      print('🔄 Updating password for user ID: $userId');

      // Update user password
      final updateUrl = Uri.parse('$supabaseUrl/auth/v1/admin/users/$userId');
      print('📡 Calling update API: ${updateUrl.toString()}');
      
      final updateResponse = await http.put(
        updateUrl,
        headers: {
          'apikey': serviceRoleKey,
          'Authorization': 'Bearer $serviceRoleKey',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'password': newPassword,
        }),
      );

      print('📥 Update response status: ${updateResponse.statusCode}');
      print('📥 Update response body: ${updateResponse.body}');

      if (updateResponse.statusCode == 200) {
        print('✅ Password reset successful!');
        return true;
      } else {
        print('❌ Password reset failed: ${updateResponse.statusCode} - ${updateResponse.body}');
        return false;
      }
    } catch (e) {
      print('❌ Error in admin API password reset: $e');
      rethrow;
    }
  }
}
