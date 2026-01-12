import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;

class CameraWidget extends StatefulWidget {
  const CameraWidget({super.key});

  @override
  State<CameraWidget> createState() => _CameraWidgetState();
}

class _CameraWidgetState extends State<CameraWidget> {
  CameraController? _controller;
  List<CameraDescription>? _cameras;
  bool _isInitialized = false;
  bool _isFrontCamera = true;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras != null && _cameras!.isNotEmpty) {
        // Find front camera explicitly - prioritize front camera for selfies
        CameraDescription? frontCamera;
        
        // First, try to find front camera
        for (final camera in _cameras!) {
          if (camera.lensDirection == CameraLensDirection.front) {
            frontCamera = camera;
            break;
          }
        }
        
        // If no front camera found, try to find any camera, but prefer front
        if (frontCamera == null) {
          // Fallback: use first available camera (shouldn't happen on most devices)
          frontCamera = _cameras!.first;
          print('Warning: Front camera not found, using: ${frontCamera.lensDirection}');
        }

        _controller = CameraController(
          frontCamera!,
          ResolutionPreset.medium,
        );

        await _controller!.initialize();
        
        // Verify we're using front camera
        if (_controller!.description.lensDirection != CameraLensDirection.front) {
          print('Warning: Camera initialized but not front camera');
        }
        
        setState(() {
          _isInitialized = true;
          _isFrontCamera = _controller!.description.lensDirection == CameraLensDirection.front;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Camera error: $e')),
        );
      }
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras == null || _cameras!.length < 2) {
      // Only one camera available, can't switch
      return;
    }

    try {
      // Dispose current controller
      await _controller?.dispose();
      
      // Find the other camera (if currently front, switch to back, and vice versa)
      final currentDirection = _controller?.description.lensDirection;
      CameraDescription? newCamera;
      
      if (currentDirection == CameraLensDirection.front) {
        // Currently front, switch to back (shouldn't happen for selfies, but handle it)
        for (final camera in _cameras!) {
          if (camera.lensDirection == CameraLensDirection.back) {
            newCamera = camera;
            break;
          }
        }
      } else {
        // Currently back, switch to front (this is what we want)
        for (final camera in _cameras!) {
          if (camera.lensDirection == CameraLensDirection.front) {
            newCamera = camera;
            break;
          }
        }
      }
      
      // If we couldn't find the opposite, just use front camera
      if (newCamera == null) {
        for (final camera in _cameras!) {
          if (camera.lensDirection == CameraLensDirection.front) {
            newCamera = camera;
            break;
          }
        }
        if (newCamera == null) {
          newCamera = _cameras!.first;
        }
      }

      _controller = CameraController(
        newCamera,
        ResolutionPreset.medium,
      );

      await _controller!.initialize();
      setState(() {
        _isFrontCamera = _controller!.description.lensDirection == CameraLensDirection.front;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to switch camera: $e')),
        );
      }
    }
  }

  Future<void> _takePicture() async {
    if (_controller == null || !_controller!.value.isInitialized) {
      return;
    }

    try {
      final image = await _controller!.takePicture();
      final directory = await getApplicationDocumentsDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = 'selfie_$timestamp.jpg';
      final filePath = path.join(directory.path, fileName);
      final file = File(image.path);
      await file.copy(filePath);

      if (mounted) {
        Navigator.pop(context, filePath);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to take picture: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Take Selfie'),
      ),
      body: _isInitialized && _controller != null
          ? Stack(
              children: [
                CameraPreview(_controller!),
                // Camera switch button (top right) - only show if not using front camera
                if (!_isFrontCamera && _cameras != null && _cameras!.length > 1)
                  Positioned(
                    top: 16,
                    right: 16,
                    child: IconButton(
                      onPressed: _switchCamera,
                      icon: const Icon(Icons.flip_camera_ios, color: Colors.white),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black54,
                      ),
                    ),
                  ),
                // Capture button (bottom center)
                Positioned(
                  bottom: 40,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: ElevatedButton.icon(
                      onPressed: _takePicture,
                      icon: const Icon(Icons.camera),
                      label: const Text('Capture'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 32, vertical: 16),
                      ),
                    ),
                  ),
                ),
                // Warning if not using front camera
                if (!_isFrontCamera)
                  Positioned(
                    top: 16,
                    left: 16,
                    right: 16,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade700,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.warning, color: Colors.white, size: 20),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Please use front camera for selfie',
                              style: TextStyle(color: Colors.white, fontSize: 12),
                            ),
                          ),
                          if (_cameras != null && _cameras!.length > 1)
                            TextButton(
                              onPressed: _switchCamera,
                              child: const Text('Switch', style: TextStyle(color: Colors.white)),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            )
          : const Center(child: CircularProgressIndicator()),
    );
  }
}

