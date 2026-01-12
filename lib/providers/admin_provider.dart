import 'package:flutter/foundation.dart';
import '../services/logs_service.dart';
import '../services/app_state.dart';
import '../config/supabase_config.dart';

class AdminProvider with ChangeNotifier {
  LogsService? _logsService;
  AppState? _appState;

  List<Map<String, dynamic>> _todayLogs = [];
  List<Map<String, dynamic>> _flaggedLogs = [];
  Map<String, dynamic>? _dashboardStats;
  bool _isLoading = false;
  String? _error;
  
  // Pagination and counts
  int _todayLogsCount = 0;
  int _flaggedLogsCount = 0;
  bool _isLoadingMoreToday = false;
  bool _isLoadingMoreFlagged = false;
  bool _hasMoreToday = true;
  bool _hasMoreFlagged = true;

  List<Map<String, dynamic>> get todayLogs => _todayLogs;
  List<Map<String, dynamic>> get flaggedLogs => _flaggedLogs;
  Map<String, dynamic>? get dashboardStats => _dashboardStats;
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get todayLogsCount => _todayLogsCount;
  int get flaggedLogsCount => _flaggedLogsCount;
  bool get isLoadingMoreToday => _isLoadingMoreToday;
  bool get isLoadingMoreFlagged => _isLoadingMoreFlagged;
  bool get hasMoreToday => _hasMoreToday;
  bool get hasMoreFlagged => _hasMoreFlagged;

  void initialize(AppState appState) {
    _appState = appState;
    _logsService = LogsService(appState);
  }

  Future<void> loadDashboardStats() async {
    if (_logsService == null || _appState == null) return;
    
    _isLoading = true;
    notifyListeners();

    try {
      // Get the admin's assigned site ID (if any)
      final siteId = _appState!.currentProfile?.assignedSiteId;
      
      // Call the RPC function with optional site_id parameter
      final response = await SupabaseConfig.client.rpc(
        'attendance_get_dashboard_stats',
        params: siteId != null ? {'p_site_id': siteId} : {},
      );
      _dashboardStats = response as Map<String, dynamic>;
    } catch (e) {
      _error = 'Failed to load stats: ${e.toString()}';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadTodayLogs({bool reset = true}) async {
    if (_logsService == null) return;
    
    if (reset) {
      _isLoading = true;
      _todayLogs = [];
      _hasMoreToday = true;
    } else {
      _isLoadingMoreToday = true;
    }
    notifyListeners();

    try {
      final logs = await _logsService!.getTodayLogs(
        limit: 20,
        offset: reset ? 0 : _todayLogs.length,
      );
      
      if (reset) {
        _todayLogs = logs;
      } else {
        _todayLogs.addAll(logs);
      }
      
      _hasMoreToday = logs.length == 20;
      
      // Load count if reset
      if (reset) {
        _todayLogsCount = await _logsService!.getTodayLogsCount();
      }
    } catch (e) {
      _error = 'Failed to load logs: ${e.toString()}';
      _hasMoreToday = false;
    }

    _isLoading = false;
    _isLoadingMoreToday = false;
    notifyListeners();
  }

  Future<void> loadFlaggedLogs({bool reset = true}) async {
    if (_logsService == null) return;
    
    if (reset) {
      _isLoading = true;
      _flaggedLogs = [];
      _hasMoreFlagged = true;
    } else {
      _isLoadingMoreFlagged = true;
    }
    notifyListeners();

    try {
      final logs = await _logsService!.getFlaggedLogs(
        limit: 20,
        offset: reset ? 0 : _flaggedLogs.length,
      );
      
      if (reset) {
        _flaggedLogs = logs;
      } else {
        _flaggedLogs.addAll(logs);
      }
      
      _hasMoreFlagged = logs.length == 20;
      
      // Load count if reset
      if (reset) {
        _flaggedLogsCount = await _logsService!.getFlaggedLogsCount();
      }
    } catch (e) {
      _error = 'Failed to load flagged logs: ${e.toString()}';
      _hasMoreFlagged = false;
    }

    _isLoading = false;
    _isLoadingMoreFlagged = false;
    notifyListeners();
  }

  Future<void> refreshAll() async {
    await Future.wait([
      loadDashboardStats(),
      loadTodayLogs(reset: true),
      loadFlaggedLogs(reset: true),
    ]);
  }
}
