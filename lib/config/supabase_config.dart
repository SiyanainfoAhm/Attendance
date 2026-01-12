import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  static String? supabaseUrl;
  static String? supabaseAnonKey;
  static String? serviceRoleKey; // Optional: for admin operations

  static Future<void> initialize() async {
    if (supabaseUrl == null || supabaseAnonKey == null) {
      throw Exception(
          'SUPABASE_URL and SUPABASE_ANON_KEY must be set before initialization');
    }

    await Supabase.initialize(
      url: supabaseUrl!,
      anonKey: supabaseAnonKey!,
    );
  }

  static SupabaseClient get client => Supabase.instance.client;
}

