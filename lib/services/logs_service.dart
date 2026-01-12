import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import '../models/attendance_log.dart';
import '../utils/constants.dart';
import 'app_state.dart';

/// Service for fetching attendance logs from Supabase
class LogsService {
  final SupabaseClient _supabase = SupabaseConfig.client;
  final AppState _appState;

  LogsService(this._appState);

  /// Get current user's logs from attendance_logs table
  /// Returns list of AttendanceLog sorted by time_utc desc
  /// 
  /// [limit] - Optional limit on number of records (default: 100)
  Future<List<AttendanceLog>> getMyLogs({int limit = 100}) async {
    try {
      final userId = _appState.userId;
      if (userId == null) {
        return [];
      }

      final response = await _supabase
          .from(AppConstants.tableLogs)
          .select()
          .eq('user_id', userId)
          .order('time_utc', ascending: false)
          .limit(limit);

      return (response as List)
          .map((json) => AttendanceLog.fromJson(json))
          .toList();
    } catch (e) {
      print('Error fetching my logs: $e');
      return [];
    }
  }

  /// Get today's logs from attendance_v_today_logs view
  /// Returns list of log maps sorted by time_utc desc
  /// 
  /// [limit] - Optional limit on number of records (default: 20)
  /// [offset] - Optional offset for pagination (default: 0)
  Future<List<Map<String, dynamic>>> getTodayLogs({
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      final response = await _supabase
          .from(AppConstants.viewTodayLogs)
          .select()
          .order('time_utc', ascending: false)
          .range(offset, offset + limit - 1);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching today logs: $e');
      return [];
    }
  }

  /// Get flagged logs from attendance_v_flagged_logs view
  /// Returns list of log maps sorted by time_utc desc
  /// 
  /// [limit] - Optional limit on number of records (default: 20)
  /// [offset] - Optional offset for pagination (default: 0)
  Future<List<Map<String, dynamic>>> getFlaggedLogs({
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      final response = await _supabase
          .from(AppConstants.viewFlaggedLogs)
          .select()
          .order('time_utc', ascending: false)
          .range(offset, offset + limit - 1);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching flagged logs: $e');
      return [];
    }
  }

  /// Get count of today's logs
  Future<int> getTodayLogsCount() async {
    try {
      // Use the dashboard stats function which has today's count
      final statsResponse = await _supabase.rpc('attendance_get_dashboard_stats');
      if (statsResponse != null && statsResponse is Map<String, dynamic>) {
        return (statsResponse['total_today'] as int?) ?? 0;
      }
      return 0;
    } catch (e) {
      print('Error fetching today logs count: $e');
      // Fallback: fetch a large batch and count (not ideal but works)
      try {
        final response = await _supabase
            .from(AppConstants.viewTodayLogs)
            .select()
            .limit(1000);
        return (response as List).length;
      } catch (e2) {
        return 0;
      }
    }
  }

  /// Get count of flagged logs (all time, not just today)
  Future<int> getFlaggedLogsCount() async {
    try {
      // Use database function for exact count
      final response = await _supabase.rpc('attendance_get_flagged_logs_count');
      if (response != null) {
        return response as int;
      }
      return 0;
    } catch (e) {
      print('Error fetching flagged logs count: $e');
      // Fallback: fetch a batch and count
      try {
        final response = await _supabase
            .from(AppConstants.viewFlaggedLogs)
            .select()
            .limit(1000);
        return (response as List).length;
      } catch (e2) {
        return 0;
      }
    }
  }

  /// Get current user's logs with date range
  /// Returns list of AttendanceLog sorted by time_utc desc
  /// 
  /// [startDate] - Start date (inclusive)
  /// [endDate] - End date (inclusive)
  /// [limit] - Optional limit on number of records (default: 100)
  Future<List<AttendanceLog>> getMyLogsByDateRange({
    required DateTime startDate,
    required DateTime endDate,
    int limit = 100,
  }) async {
    try {
      final userId = _appState.userId;
      if (userId == null) {
        return [];
      }

      final startDateStr = startDate.toUtc().toIso8601String();
      final endDateStr = endDate.toUtc().toIso8601String();

      final response = await _supabase
          .from(AppConstants.tableLogs)
          .select()
          .eq('user_id', userId)
          .gte('time_utc', startDateStr)
          .lte('time_utc', endDateStr)
          .order('time_utc', ascending: false)
          .limit(limit);

      return (response as List)
          .map((json) => AttendanceLog.fromJson(json))
          .toList();
    } catch (e) {
      print('Error fetching logs by date range: $e');
      return [];
    }
  }

  /// Get current user's today logs
  /// Returns list of AttendanceLog sorted by time_utc desc
  Future<List<AttendanceLog>> getMyTodayLogs() async {
    try {
      final userId = _appState.userId;
      if (userId == null) {
        return [];
      }

      final today = DateTime.now().toUtc();
      final startOfDay = DateTime.utc(today.year, today.month, today.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      return await getMyLogsByDateRange(
        startDate: startOfDay,
        endDate: endOfDay,
      );
    } catch (e) {
      print('Error fetching my today logs: $e');
      return [];
    }
  }
}

