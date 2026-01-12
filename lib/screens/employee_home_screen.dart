import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/app_state.dart';
import '../providers/attendance_provider.dart';
import '../utils/date_time_utils.dart';
import 'clock_screen.dart';
import 'my_logs_screen.dart';

class StudentHomeScreen extends StatefulWidget {
  const StudentHomeScreen({super.key});

  @override
  State<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends State<StudentHomeScreen> {
  Timer? _locationUpdateTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final appState = Provider.of<AppState>(context, listen: false);
      final attendanceProvider =
          Provider.of<AttendanceProvider>(context, listen: false);

      if (appState.userId != null) {
        attendanceProvider.loadUserSite(appState.userId!);
        attendanceProvider.syncOfflineLogs();
        // Check clock status
        attendanceProvider.checkClockStatus();
        // Initial location update
        attendanceProvider.updateLocation();
      }

      // Start automatic location updates every minute
      _locationUpdateTimer = Timer.periodic(
        const Duration(minutes: 1),
        (timer) {
          if (mounted) {
            attendanceProvider.updateLocation();
          }
        },
      );
    });
  }

  @override
  void dispose() {
    _locationUpdateTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Consumer<AppState>(
          builder: (context, appState, _) {
            return Text('Welcome, ${appState.currentProfile?.name ?? 'Student'}');
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const MyLogsScreen(),
                ),
              );
            },
            tooltip: 'My Logs',
          ),
          IconButton(
            icon: const Icon(Icons.sync),
            onPressed: () {
              Provider.of<AttendanceProvider>(context, listen: false)
                  .syncOfflineLogs();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Syncing offline logs...')),
              );
            },
            tooltip: 'Sync',
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await Provider.of<AppState>(context, listen: false).signOut();
            },
            tooltip: 'Logout',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Location Status Card
            Consumer<AttendanceProvider>(
              builder: (context, attendanceProvider, _) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Location Status',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          onPressed: () async {
                            final success = await attendanceProvider.updateLocation();
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    success
                                        ? 'Location updated successfully'
                                        : 'Failed to update location. Please try again.',
                                  ),
                                  backgroundColor: success ? Colors.green : Colors.red,
                                  duration: const Duration(seconds: 2),
                                  behavior: SnackBarBehavior.floating,
                                  margin: const EdgeInsets.all(16),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.location_on),
                          label: const Text('Update Location'),
                        ),
                        const SizedBox(height: 12),
                        if (attendanceProvider.userSite != null) ...[
                          Text(
                            'Site: ${attendanceProvider.userSite!.name}',
                            style: const TextStyle(fontSize: 14),
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (attendanceProvider.currentPosition != null) ...[
                          Text(
                            'Lat: ${attendanceProvider.currentPosition!.latitude.toStringAsFixed(6)}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          Text(
                            'Lng: ${attendanceProvider.currentPosition!.longitude.toStringAsFixed(6)}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          Text(
                            'Accuracy: ${attendanceProvider.currentPosition!.accuracy.toStringAsFixed(2)}m',
                            style: const TextStyle(fontSize: 12),
                          ),
                          const SizedBox(height: 8),
                          if (attendanceProvider.isMockLocation)
                            const Chip(
                              label: Text('⚠️ Mock Location Detected'),
                              backgroundColor: Colors.red,
                            ),
                          if (attendanceProvider.geoStatus != null)
                            Chip(
                              label: Text('📍 ${attendanceProvider.geoStatus}'),
                              backgroundColor:
                                  attendanceProvider.geoStatus == 'inside'
                                      ? Colors.green
                                      : Colors.orange,
                            ),
                        ] else
                          const Text(
                            'Location not available',
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
            // Real-Time Hours Tracking Card
            Consumer<AttendanceProvider>(
              builder: (context, attendanceProvider, _) {
                if (!attendanceProvider.isTracking) {
                  return const SizedBox.shrink();
                }
                
                return Card(
                  color: Colors.blue.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.access_time, color: Colors.blue.shade700),
                            const SizedBox(width: 8),
                            const Text(
                              'Hours Worked Today',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Total Hours
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Total Hours',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  attendanceProvider.formattedHoursWorked ?? '0h 0m',
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue.shade700,
                                  ),
                                ),
                              ],
                            ),
                            // Productive Hours (In Zone)
                            if (attendanceProvider.userSite != null)
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    'In Zone',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    attendanceProvider.formattedProductiveHours ?? '0h 0m',
                                    style: TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.green.shade700,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                        if (attendanceProvider.clockInTime != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.access_time, size: 16, color: Colors.blue.shade700),
                                const SizedBox(width: 8),
                                Text(
                                  'Checked in at: ${DateTimeUtils.formatTime12HourShort(attendanceProvider.clockInTime!)}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.blue.shade700,
                                    fontWeight: FontWeight.w500,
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
              },
            ),
            const SizedBox(height: 24),
            // Check In/Out Buttons
            const Text(
              'Check In/Out',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Consumer<AttendanceProvider>(
                      builder: (context, attendanceProvider, _) {
                        final isClockedIn = attendanceProvider.isClockedIn;
                        final isClockedOut = attendanceProvider.isClockedOut;
                        
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: isClockedIn
                                    ? null
                                    : () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) => const ClockScreen(
                                              punchType: 'IN',
                                            ),
                                          ),
                                        );
                                      },
                                icon: const Icon(Icons.login),
                                label: Text(isClockedIn ? 'Already Checked In' : 'Check In'),
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                  backgroundColor: isClockedIn ? Colors.grey : Colors.green,
                                  foregroundColor: Colors.white,
                                  disabledBackgroundColor: Colors.grey.shade400,
                                  disabledForegroundColor: Colors.white70,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: isClockedOut
                                    ? null
                                    : () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) => const ClockScreen(
                                              punchType: 'OUT',
                                            ),
                                          ),
                                        );
                                      },
                                icon: const Icon(Icons.logout),
                                label: Text(isClockedOut ? 'Already Checked Out' : 'Check Out'),
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                  backgroundColor: isClockedOut ? Colors.grey : Colors.red,
                                  foregroundColor: Colors.white,
                                  disabledBackgroundColor: Colors.grey.shade400,
                                  disabledForegroundColor: Colors.white70,
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

