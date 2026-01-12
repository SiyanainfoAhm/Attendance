/// Result model for punch operations (check in/out)
class PunchResult {
  /// Whether the punch was successful
  final bool success;

  /// Message describing the result
  final String message;

  /// Whether the punch was saved offline
  final bool savedOffline;

  /// Optional error details
  final String? error;

  /// Optional punch ID (for offline saves)
  final String? punchId;

  PunchResult({
    required this.success,
    required this.message,
    this.savedOffline = false,
    this.error,
    this.punchId,
  });

  /// Create success result
  factory PunchResult.success({
    required String message,
    bool savedOffline = false,
    String? punchId,
  }) {
    return PunchResult(
      success: true,
      message: message,
      savedOffline: savedOffline,
      punchId: punchId,
    );
  }

  /// Create error result
  factory PunchResult.error({
    required String message,
    String? error,
  }) {
    return PunchResult(
      success: false,
      message: message,
      error: error,
    );
  }

  @override
  String toString() {
    return 'PunchResult(success: $success, message: $message, savedOffline: $savedOffline, error: $error)';
  }
}

