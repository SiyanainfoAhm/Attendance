import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:io';
import '../services/app_state.dart';
import '../providers/attendance_provider.dart';
import '../widgets/camera_widget.dart';
import 'package:device_info_plus/device_info_plus.dart';

class ClockScreen extends StatefulWidget {
  final String punchType;

  const ClockScreen({super.key, required this.punchType});

  @override
  State<ClockScreen> createState() => _ClockScreenState();
}

class _ClockScreenState extends State<ClockScreen> {
  String? _capturedImagePath;
  final _remarksController = TextEditingController();
  String? _deviceId;
  Timer? _locationUpdateTimer;

  @override
  void initState() {
    super.initState();
    _getDeviceId();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final attendanceProvider =
          Provider.of<AttendanceProvider>(context, listen: false);
      // Initial location update
      attendanceProvider.updateLocation();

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

  Future<void> _getDeviceId() async {
    try {
      final deviceInfo = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final androidInfo = await deviceInfo.androidInfo;
        _deviceId = androidInfo.id;
      } else if (Platform.isIOS) {
        final iosInfo = await deviceInfo.iosInfo;
        _deviceId = iosInfo.identifierForVendor;
      }
    } catch (e) {
      _deviceId = 'unknown';
    }
    setState(() {});
  }

  @override
  void dispose() {
    _locationUpdateTimer?.cancel();
    _remarksController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    // If no selfie is captured, navigate to CameraWidget first
    if (_capturedImagePath == null || _capturedImagePath!.isEmpty) {
      final imagePath = await Navigator.push<String>(
        context,
        MaterialPageRoute(
          builder: (context) => const CameraWidget(),
        ),
      );
      
      if (imagePath == null || imagePath.isEmpty) {
        // User cancelled camera, don't proceed
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Selfie capture is required'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
      
      // Update the captured image path
      setState(() {
        _capturedImagePath = imagePath;
      });
    }

    final appState = Provider.of<AppState>(context, listen: false);
    final attendanceProvider =
        Provider.of<AttendanceProvider>(context, listen: false);

    if (appState.userId == null) return;

    final success = await attendanceProvider.submitAttendance(
      userId: appState.userId!,
      punchType: widget.punchType,
      imagePath: _capturedImagePath,
      deviceId: _deviceId,
      remarks: _remarksController.text.trim().isEmpty
          ? null
          : _remarksController.text.trim(),
    );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Successfully checked ${widget.punchType == 'IN' ? 'in' : 'out'}'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } else {
      // Get specific error message
      String errorMessage = attendanceProvider.error ?? 'Failed to submit';
      
      // Check if it's a photo-related error and make it more user-friendly
      if (errorMessage.toLowerCase().contains('selfie') || 
          errorMessage.toLowerCase().contains('face') ||
          errorMessage.toLowerCase().contains('photo') ||
          errorMessage.toLowerCase().contains('image')) {
        if (errorMessage.toLowerCase().contains('no face detected')) {
          errorMessage = 'Photo Issue: No face detected in the photo. Please take a clear selfie with your face visible.';
        } else if (errorMessage.toLowerCase().contains('face detection failed')) {
          errorMessage = 'Photo Issue: Unable to process the photo. Please try taking another selfie.';
        } else if (errorMessage.toLowerCase().contains('cancelled') || 
                   errorMessage.toLowerCase().contains('failed')) {
          errorMessage = 'Photo Issue: Selfie capture failed. Please try again and ensure your camera is working properly.';
        } else {
          errorMessage = 'Photo Issue: $errorMessage';
        }
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Check ${widget.punchType == 'IN' ? 'In' : 'Out'}'),
      ),
      body: Consumer<AttendanceProvider>(
        builder: (context, attendanceProvider, _) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        const Text(
                          'Capture Selfie',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (_capturedImagePath != null)
                          Image.file(
                            File(_capturedImagePath!),
                            height: 200,
                            fit: BoxFit.cover,
                          )
                        else
                          const Icon(Icons.camera_alt, size: 64),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () async {
                            final imagePath = await Navigator.push<String>(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const CameraWidget(),
                              ),
                            );
                            if (imagePath != null) {
                              setState(() {
                                _capturedImagePath = imagePath;
                              });
                            }
                          },
                          icon: const Icon(Icons.camera),
                          label: const Text('Take Photo'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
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
                          const Text('Location not available'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _remarksController,
                  decoration: const InputDecoration(
                    labelText: 'Remarks (Optional)',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: attendanceProvider.isLoading ? null : _handleSubmit,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: widget.punchType == 'IN'
                        ? Colors.green
                        : Colors.red,
                  ),
                  child: attendanceProvider.isLoading
                      ? const CircularProgressIndicator()
                      : Text('Check ${widget.punchType == 'IN' ? 'In' : 'Out'}'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

