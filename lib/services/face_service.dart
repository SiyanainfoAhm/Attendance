import 'dart:io';
import 'dart:typed_data';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;
import '../models/face_check_result.dart';

/// Service for face detection using Google ML Kit
class FaceService {
  late final FaceDetector _faceDetector;

  FaceService() {
    // Initialize face detector with options
    final options = FaceDetectorOptions(
      enableClassification: false, // We don't need classification
      enableLandmarks: false, // We don't need landmarks
      enableContours: false, // We don't need contours
      enableTracking: false, // We don't need tracking
      minFaceSize: 0.1, // Minimum face size (10% of image)
      performanceMode: FaceDetectorMode.fast, // Fast mode for quick detection
    );

    _faceDetector = FaceDetector(options: options);
  }

  /// Detect faces from local image file
  /// Returns FaceCheckResult with hasFace and faceCount
  /// 
  /// [imagePath] - Path to the local image file
  Future<FaceCheckResult> detectFaceFromFile(String imagePath) async {
    try {
      // Check if file exists
      final file = File(imagePath);
      if (!await file.exists()) {
        return FaceCheckResult.error('Image file not found: $imagePath');
      }

      // Read image file
      final imageBytes = await file.readAsBytes();
      if (imageBytes.isEmpty) {
        return FaceCheckResult.error('Image file is empty');
      }

      // Convert to InputImage
      final inputImage = InputImage.fromFilePath(imagePath);

      // Detect faces
      final List<Face> faces = await _faceDetector.processImage(inputImage);

      // Process result
      final faceCount = faces.length;
      final hasFace = faceCount >= 1;

      return FaceCheckResult.success(
        hasFace: hasFace,
        faceCount: faceCount,
      );
    } on Exception catch (e) {
      return FaceCheckResult.error('Face detection failed: ${e.toString()}');
    } catch (e) {
      return FaceCheckResult.error('Unexpected error: ${e.toString()}');
    }
  }

  /// Detect faces from image bytes
  /// Returns FaceCheckResult with hasFace and faceCount
  /// 
  /// [imageBytes] - Image file bytes
  /// [imageRotation] - Image rotation (InputImageRotation)
  /// Note: This method saves bytes to temp file for processing
  Future<FaceCheckResult> detectFaceFromBytes(
    List<int> imageBytes, {
    InputImageRotation imageRotation = InputImageRotation.rotation0deg,
  }) async {
    try {
      if (imageBytes.isEmpty) {
        return FaceCheckResult.error('Image bytes are empty');
      }

      // Decode image to verify it's valid
      final decodedImage = img.decodeImage(Uint8List.fromList(imageBytes));
      if (decodedImage == null) {
        return FaceCheckResult.error('Failed to decode image');
      }

      // Save to temporary file for processing
      final tempFile = File('${Directory.systemTemp.path}/face_check_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await tempFile.writeAsBytes(imageBytes);

      try {
        // Use file-based detection
        final result = await detectFaceFromFile(tempFile.path);
        return result;
      } finally {
        // Clean up temp file
        if (await tempFile.exists()) {
          await tempFile.delete();
        }
      }
    } on Exception catch (e) {
      return FaceCheckResult.error('Face detection failed: ${e.toString()}');
    } catch (e) {
      return FaceCheckResult.error('Unexpected error: ${e.toString()}');
    }
  }

  /// Check if image has at least one face
  /// Returns true if face detected, false otherwise
  /// 
  /// [imagePath] - Path to the local image file
  Future<bool> hasFace(String imagePath) async {
    final result = await detectFaceFromFile(imagePath);
    return result.hasFace;
  }

  /// Get face count from image
  /// Returns number of faces detected
  /// 
  /// [imagePath] - Path to the local image file
  Future<int> getFaceCount(String imagePath) async {
    final result = await detectFaceFromFile(imagePath);
    return result.faceCount;
  }

  /// Dispose face detector resources
  void dispose() {
    _faceDetector.close();
  }
}

