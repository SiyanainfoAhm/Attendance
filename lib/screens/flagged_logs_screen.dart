import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/admin_provider.dart';
import '../utils/date_time_utils.dart';

class FlaggedLogsScreen extends StatefulWidget {
  const FlaggedLogsScreen({super.key});

  @override
  State<FlaggedLogsScreen> createState() => _FlaggedLogsScreenState();
}

class _FlaggedLogsScreenState extends State<FlaggedLogsScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final adminProvider = Provider.of<AdminProvider>(context, listen: false);
      adminProvider.loadFlaggedLogs(reset: true);
    });
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      final adminProvider = Provider.of<AdminProvider>(context, listen: false);
      if (!adminProvider.isLoadingMoreFlagged &&
          adminProvider.hasMoreFlagged &&
          !_isLoading) {
        _isLoading = true;
        adminProvider.loadFlaggedLogs(reset: false).then((_) {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Consumer<AdminProvider>(
          builder: (context, adminProvider, _) {
            return Text(
              'Flagged Logs (${adminProvider.flaggedLogsCount})',
            );
          },
        ),
      ),
      body: Consumer<AdminProvider>(
        builder: (context, adminProvider, _) {
          if (adminProvider.isLoading && adminProvider.flaggedLogs.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (adminProvider.flaggedLogs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.flag_outlined,
                    size: 64,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No Flagged Logs',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'All attendance records are clean',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[500],
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              await adminProvider.loadFlaggedLogs(reset: true);
            },
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: adminProvider.flaggedLogs.length +
                  (adminProvider.isLoadingMoreFlagged ? 1 : 0),
              itemBuilder: (context, index) {
                if (index >= adminProvider.flaggedLogs.length) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16.0),
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                final log = adminProvider.flaggedLogs[index];
                return _buildLogCard(log, isFlagged: true);
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildLogCard(Map<String, dynamic> log, {required bool isFlagged}) {
    final timeUtc = DateTime.parse(log['time_utc'] as String).toUtc();
    final formattedTime = DateTimeUtils.formatTime12Hour(timeUtc);
    final formattedDate = DateTimeUtils.formatDate(timeUtc);
    final isClockIn = log['punch_type'] == 'IN';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isFlagged
            ? BorderSide(color: Colors.red.shade300, width: 1.5)
            : BorderSide.none,
      ),
      color: isFlagged ? Colors.red.shade50 : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 14.0),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: isClockIn
                    ? Colors.green.shade100
                    : Colors.orange.shade100,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isClockIn ? Icons.login : Icons.logout,
                color: isClockIn ? Colors.green.shade700 : Colors.orange.shade700,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          log['name'] ?? 'Unknown',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: isClockIn
                              ? Colors.green.shade100
                              : Colors.orange.shade100,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          log['punch_type'] ?? '',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: isClockIn
                                ? Colors.green.shade700
                                : Colors.orange.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.access_time,
                        size: 12,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          '$formattedTime • $formattedDate',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[700],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (log['geo_status'] != null)
                        _buildStatusChip(
                          '📍 ${log['geo_status']}',
                          log['geo_status'] == 'inside'
                              ? Colors.green
                              : Colors.orange,
                        ),
                      if (log['is_mock_location'] == true)
                        _buildStatusChip(
                          '⚠️ Mock GPS',
                          Colors.red,
                        ),
                      if (log['is_offline'] == true)
                        _buildStatusChip(
                          '📴 Offline',
                          Colors.grey,
                        ),
                      if (log['face_status'] != null)
                        _buildStatusChip(
                          '👤 ${log['face_status']}',
                          log['face_status'] == 'passed'
                              ? Colors.green
                              : Colors.red,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              flex: 0,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (log['role'] != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        log['role'],
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          color: Colors.blue.shade700,
                        ),
                      ),
                    ),
                  if (log['site_name'] != null) ...[
                    const SizedBox(height: 4),
                    SizedBox(
                      width: 100,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.location_on,
                            size: 11,
                            color: Colors.grey[600],
                          ),
                          const SizedBox(width: 2),
                          Flexible(
                            child: Text(
                              log['site_name'],
                              style: TextStyle(
                                fontSize: 9,
                                color: Colors.grey[600],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.end,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: _darkenColor(color, 0.3).withOpacity(0.2),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w600,
          color: _darkenColor(color, 0.3),
        ),
      ),
    );
  }

  Color _darkenColor(Color color, double amount) {
    assert(amount >= 0 && amount <= 1);
    final hsl = HSLColor.fromColor(color);
    final hslDark = hsl.withLightness((hsl.lightness - amount).clamp(0.0, 1.0));
    return hslDark.toColor();
  }
}

