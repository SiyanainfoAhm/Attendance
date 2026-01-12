import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../services/app_state.dart';
import '../services/logs_service.dart';
import '../services/offline_punch_store.dart';
import '../models/attendance_log.dart';
import '../models/offline_punch_hive.dart';
import '../utils/date_time_utils.dart';

class MyLogsScreen extends StatefulWidget {
  const MyLogsScreen({super.key});

  @override
  State<MyLogsScreen> createState() => _MyLogsScreenState();
}

class _MyLogsScreenState extends State<MyLogsScreen> {
  LogsService? _logsService;
  final OfflinePunchStore _offlineStore = OfflinePunchStore();
  List<AttendanceLog> _logs = [];
  List<OfflinePunchHive> _offlineLogs = [];
  bool _isLoading = false;
  String? _error;
  bool _isOffline = false;

  @override
  void initState() {
    super.initState();
    _initializeAndLoadLogs();
  }

  Future<void> _initializeAndLoadLogs() async {
    final appState = Provider.of<AppState>(context, listen: false);
    _logsService = LogsService(appState);
    await _loadLogs();
  }

  Future<void> _loadLogs() async {
    if (_logsService == null) return;
    
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Check connectivity
      final connectivity = Connectivity();
      final connectivityResult = await connectivity.checkConnectivity();
      _isOffline = connectivityResult == ConnectivityResult.none;

      if (_isOffline) {
        // Load offline logs from Hive
        _offlineLogs = _offlineStore.getAllPunches()
            .where((punch) => punch.punchType != 'TRACKING') // Exclude tracking points
            .toList();
        _logs = [];
        _error = 'No internet connection. Showing offline logs only.';
      } else {
        // Try to load online logs
    try {
      _logs = await _logsService!.getMyLogs();
          _offlineLogs = [];
          
          // Also load unsynced offline logs to show pending sync
          final unsyncedPunches = _offlineStore.getUnsyncedPunches()
              .where((punch) => punch.punchType != 'TRACKING')
              .toList();
          _offlineLogs = unsyncedPunches;
        } catch (e) {
          // If online fetch fails, show offline logs
          _offlineLogs = _offlineStore.getAllPunches()
              .where((punch) => punch.punchType != 'TRACKING')
              .toList();
          _logs = [];
          _error = 'Failed to load online logs. Showing offline logs. Error: ${e.toString()}';
        }
      }
    } catch (e) {
      _error = 'Failed to load logs: ${e.toString()}';
      // Try to show offline logs as fallback
      try {
        _offlineLogs = _offlineStore.getAllPunches()
            .where((punch) => punch.punchType != 'TRACKING')
            .toList();
      } catch (offlineError) {
        // If even offline fails, show error
      }
    } finally {
      if (mounted) {
      setState(() {
        _isLoading = false;
      });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Logs'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadLogs,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _error!,
                        style: const TextStyle(color: Colors.red),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadLogs,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : (_logs.isEmpty && _offlineLogs.isEmpty)
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.history, size: 64, color: Colors.grey[400]),
                          const SizedBox(height: 16),
                          Text(
                            'No logs found',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.grey[600],
                            ),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 8),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 32),
                              child: Text(
                                _error!,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.orange[700],
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadLogs,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16.0),
                        itemCount: _logs.length + _offlineLogs.length,
                        itemBuilder: (context, index) {
                          // Show online logs first, then offline logs
                          if (index < _logs.length) {
                          final log = _logs[index];
                            return _buildLogCard(log, isOffline: false);
                          } else {
                            final offlineLog = _offlineLogs[index - _logs.length];
                            return _buildOfflineLogCard(offlineLog);
                          }
                        },
                      ),
                    ),
    );
  }

  Widget _buildLogCard(AttendanceLog log, {bool isOffline = false}) {
    final formattedDate = DateTimeUtils.formatDate(log.timeUtc);
    final formattedTime = DateTimeUtils.formatTime12Hour(log.timeUtc);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: log.isClockIn ? Colors.green : Colors.red,
                  child: Icon(
                    log.isClockIn ? Icons.login : Icons.logout,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        log.punchType,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '$formattedDate at $formattedTime',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (log.lat != null && log.lng != null) ...[
              Row(
                children: [
                  const Icon(Icons.location_on, size: 16, color: Colors.grey),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${log.lat!.toStringAsFixed(6)}, ${log.lng!.toStringAsFixed(6)}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
              if (log.accuracyM != null)
                Padding(
                  padding: const EdgeInsets.only(left: 20, top: 4),
                  child: Text(
                    'Accuracy: ${log.accuracyM!.toStringAsFixed(2)}m',
                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                  ),
                ),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (log.geoStatus != null)
                  Chip(
                    label: Text('📍 ${log.geoStatus}'),
                    labelStyle: const TextStyle(fontSize: 11),
                    padding: EdgeInsets.zero,
                    backgroundColor: log.geoStatus == 'inside'
                        ? Colors.green.shade100
                        : Colors.orange.shade100,
                  ),
                if (log.faceStatus != null)
                  Chip(
                    label: Text('👤 ${log.faceStatus}'),
                    labelStyle: const TextStyle(fontSize: 11),
                    padding: EdgeInsets.zero,
                  ),
                if (log.isOffline)
                  const Chip(
                    label: Text('📴 Offline'),
                    labelStyle: TextStyle(fontSize: 11),
                    padding: EdgeInsets.zero,
                    backgroundColor: Colors.orange,
                  ),
                if (log.isMockLocation)
                  const Chip(
                    label: Text('⚠️ Mock Location'),
                    labelStyle: TextStyle(fontSize: 11),
                    padding: EdgeInsets.zero,
                    backgroundColor: Colors.red,
                  ),
              ],
            ),
            if (log.remarks != null && log.remarks!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.note, size: 16, color: Colors.grey),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        log.remarks!,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildOfflineLogCard(OfflinePunchHive offlineLog) {
    final formattedDate = DateTimeUtils.formatDate(offlineLog.timeUtc);
    final formattedTime = DateTimeUtils.formatTime12Hour(offlineLog.timeUtc);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: Colors.orange.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: offlineLog.punchType == 'IN' ? Colors.green : Colors.red,
                  child: Icon(
                    offlineLog.punchType == 'IN' ? Icons.login : Icons.logout,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            offlineLog.punchType,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.orange,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'OFFLINE',
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '$formattedDate at $formattedTime',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (offlineLog.lat != null && offlineLog.lng != null) ...[
              Row(
                children: [
                  const Icon(Icons.location_on, size: 16, color: Colors.grey),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${offlineLog.lat!.toStringAsFixed(6)}, ${offlineLog.lng!.toStringAsFixed(6)}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
              if (offlineLog.accuracy != null)
                Padding(
                  padding: const EdgeInsets.only(left: 20, top: 4),
                  child: Text(
                    'Accuracy: ${offlineLog.accuracy!.toStringAsFixed(2)}m',
                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                  ),
                ),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (offlineLog.geoStatus != null)
                  Chip(
                    label: Text('📍 ${offlineLog.geoStatus}'),
                    labelStyle: const TextStyle(fontSize: 11),
                    padding: EdgeInsets.zero,
                    backgroundColor: offlineLog.geoStatus == 'inside'
                        ? Colors.green.shade100
                        : Colors.orange.shade100,
                  ),
                if (offlineLog.faceStatus != null)
                  Chip(
                    label: Text('👤 ${offlineLog.faceStatus}'),
                    labelStyle: const TextStyle(fontSize: 11),
                    padding: EdgeInsets.zero,
                  ),
                const Chip(
                  label: Text('📴 Offline'),
                  labelStyle: TextStyle(fontSize: 11),
                  padding: EdgeInsets.zero,
                  backgroundColor: Colors.orange,
                ),
                if (offlineLog.isMock)
                  const Chip(
                    label: Text('⚠️ Mock Location'),
                    labelStyle: TextStyle(fontSize: 11),
                    padding: EdgeInsets.zero,
                    backgroundColor: Colors.red,
                  ),
                if (!offlineLog.synced)
                  const Chip(
                    label: Text('⏳ Pending Sync'),
                    labelStyle: TextStyle(fontSize: 11),
                    padding: EdgeInsets.zero,
                    backgroundColor: Colors.blue,
                  ),
              ],
            ),
            if (offlineLog.remarks != null && offlineLog.remarks!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.note, size: 16, color: Colors.grey),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        offlineLog.remarks!,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

