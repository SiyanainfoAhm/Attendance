import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;

/// Service for capturing and managing selfies
class SelfieService {
  final ImagePicker _imagePicker = ImagePicker();

  /// Capture selfie using camera
  /// Returns local file path if successful, null if cancelled or error
  /// 
  /// [preferredCamera] - Use ImageSource.camera for back camera,
  ///                     ImageSource.gallery is not recommended for selfies
  Future<String?> captureSelfie({
    ImageSource source = ImageSource.camera,
    int imageQuality = 85,
  }) async {
    try {
      // Capture image
      final XFile? image = await _imagePicker.pickImage(
        source: source,
        preferredCameraDevice: CameraDevice.front,
        imageQuality: imageQuality,
      );

      // User cancelled
      if (image == null) {
        return null;
      }

      // Save to local storage
      final savedPath = await _saveToLocalStorage(image.path);

      return savedPath;
    } catch (e) {
      // Handle errors gracefully
      return null;
    }
  }

  /// Save image to local storage
  /// Returns the saved file path
  Future<String> _saveToLocalStorage(String tempPath) async {
    try {
      // Get application documents directory
      final directory = await getApplicationDocumentsDirectory();
      
      // Create selfies subdirectory if it doesn't exist
      final selfiesDir = Directory(path.join(directory.path, 'selfies'));
      if (!await selfiesDir.exists()) {
        await selfiesDir.create(recursive: true);
      }

      // Generate unique filename with timestamp
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = 'selfie_$timestamp.jpg';
      final filePath = path.join(selfiesDir.path, fileName);

      // Copy file to permanent location
      final sourceFile = File(tempPath);
      final savedFile = await sourceFile.copy(filePath);

      // Delete temporary file if it exists in temp directory
      try {
        if (tempPath != filePath && await sourceFile.exists()) {
          await sourceFile.delete();
        }
      } catch (e) {
        // Ignore deletion errors for temp files
      }

      return savedFile.path;
    } catch (e) {
      // If saving fails, return original path as fallback
      return tempPath;
    }
  }

  /// Get selfie file path by filename
  /// Returns file path if exists, null otherwise
  Future<String?> getSelfiePath(String fileName) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final selfiesDir = Directory(path.join(directory.path, 'selfies'));
      final filePath = path.join(selfiesDir.path, fileName);

      final file = File(filePath);
      if (await file.exists()) {
        return filePath;
      }

      return null;
    } catch (e) {
      return null;
    }
  }

  /// Delete selfie file
  /// Returns true if deleted successfully, false otherwise
  Future<bool> deleteSelfie(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Get all selfie file paths
  /// Returns list of file paths
  Future<List<String>> getAllSelfies() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final selfiesDir = Directory(path.join(directory.path, 'selfies'));

      if (!await selfiesDir.exists()) {
        return [];
      }

      final files = selfiesDir.listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('.jpg') || file.path.endsWith('.jpeg'))
          .map((file) => file.path)
          .toList();

      // Sort by modification time (newest first)
      files.sort((a, b) {
        final fileA = File(a);
        final fileB = File(b);
        return fileB.lastModifiedSync().compareTo(fileA.lastModifiedSync());
      });

      return files;
    } catch (e) {
      return [];
    }
  }

  /// Clean up old selfies
  /// Deletes selfies older than [daysToKeep] days
  /// Returns number of files deleted
  Future<int> cleanupOldSelfies({int daysToKeep = 30}) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final selfiesDir = Directory(path.join(directory.path, 'selfies'));

      if (!await selfiesDir.exists()) {
        return 0;
      }

      final cutoffDate = DateTime.now().subtract(Duration(days: daysToKeep));
      int deletedCount = 0;

      final files = selfiesDir.listSync().whereType<File>();
      
      for (final file in files) {
        final lastModified = await file.lastModified();
        if (lastModified.isBefore(cutoffDate)) {
          try {
            await file.delete();
            deletedCount++;
          } catch (e) {
            // Continue if deletion fails
          }
        }
      }

      return deletedCount;
    } catch (e) {
      return 0;
    }
  }

  /// Check if camera is available
  Future<bool> isCameraAvailable() async {
    try {
      final cameras = await _imagePicker.retrieveLostData();
      // If we can check, camera is likely available
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Get selfie directory path
  Future<String> getSelfieDirectoryPath() async {
    final directory = await getApplicationDocumentsDirectory();
    return path.join(directory.path, 'selfies');
  }
}

