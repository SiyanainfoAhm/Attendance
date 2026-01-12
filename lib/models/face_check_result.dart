/// Result model for face detection operations
class FaceCheckResult {
  /// Whether at least one face was detected
  final bool hasFace;

  /// Number of faces detected in the image
  final int faceCount;

  /// Error message if face detection failed
  final String? error;

  FaceCheckResult({
    required this.hasFace,
    required this.faceCount,
    this.error,
  });

  /// Check if face detection was successful
  bool get isSuccess => error == null;

  /// Create success result
  factory FaceCheckResult.success({
    required bool hasFace,
    required int faceCount,
  }) {
    return FaceCheckResult(
      hasFace: hasFace,
      faceCount: faceCount,
    );
  }

  /// Create error result
  factory FaceCheckResult.error(String error) {
    return FaceCheckResult(
      hasFace: false,
      faceCount: 0,
      error: error,
    );
  }

  @override
  String toString() {
    if (error != null) {
      return 'FaceCheckResult(error: $error)';
    }
    return 'FaceCheckResult(hasFace: $hasFace, faceCount: $faceCount)';
  }
}

