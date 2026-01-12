import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/app_state.dart';
import '../providers/attendance_provider.dart';
import 'clock_screen.dart';

class StudentDashboard extends StatefulWidget {
  const StudentDashboard({super.key});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  Timer? _locationUpdateTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final appState = Provider.of<AppState>(context, listen: false);
      final attendanceProvider =
          Provider.of<AttendanceProvider>(context, listen: false);

      if (appState.currentProfile != null && appState.userId != null) {
        attendanceProvider.loadUserSite(appState.userId!);
        attendanceProvider.syncOfflineLogs();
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
        title: const Text('Student Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync),
            onPressed: () {
              Provider.of<AttendanceProvider>(context, listen: false)
                  .syncOfflineLogs();
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await Provider.of<AppState>(context, listen: false).signOut();
            },
          ),
        ],
      ),
      body: Consumer2<AppState, AttendanceProvider>(
        builder: (context, appState, attendanceProvider, _) {
          final userProfile = appState.currentProfile;

          if (userProfile == null) {
            return const Center(child: CircularProgressIndicator());
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome, ${userProfile.name}',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text('Role: ${userProfile.role}'),
                        if (attendanceProvider.userSite != null) ...[
                          const SizedBox(height: 8),
                          Text(
                              'Site: ${attendanceProvider.userSite!.name}'),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (attendanceProvider.userSite != null) ...[
                  Card(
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
                          if (attendanceProvider.currentPosition != null) ...[
                            Text(
                                'Lat: ${attendanceProvider.currentPosition!.latitude.toStringAsFixed(6)}'),
                            Text(
                                'Lng: ${attendanceProvider.currentPosition!.longitude.toStringAsFixed(6)}'),
                            Text(
                                'Accuracy: ${attendanceProvider.currentPosition!.accuracy.toStringAsFixed(2)}m'),
                            const SizedBox(height: 8),
                            if (attendanceProvider.isMockLocation)
                              const Chip(
                                label: Text('⚠️ Mock Location Detected'),
                                backgroundColor: Colors.red,
                              ),
                            if (attendanceProvider.geoStatus != null)
                              Chip(
                                label: Text(
                                    '📍 ${attendanceProvider.geoStatus}'),
                                backgroundColor: attendanceProvider.geoStatus ==
                                        'inside'
                                    ? Colors.green
                                    : Colors.orange,
                              ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Check In/Out',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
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
                                      disabledBackgroundColor: Colors.grey.shade400,
                                      disabledForegroundColor: Colors.white70,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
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
          );
        },
      ),
    );
  }
}

