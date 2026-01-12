class AppConstants {
  // Table names
  static const String tableSites = 'attendance_sites';
  static const String tableProfiles = 'attendance_profiles';
  static const String tableLogs = 'attendance_logs';
  static const String tableFaceEnrollments = 'attendance_face_enrollments';

  // View names
  static const String viewTodayLogs = 'attendance_v_today_logs';
  static const String viewFlaggedLogs = 'attendance_v_flagged_logs';

  // Roles
  static const String roleAdmin = 'admin';
  static const String roleStudent = 'student';

  // Punch types
  static const String punchIn = 'IN';
  static const String punchOut = 'OUT';

  // Geo status
  static const String geoInside = 'inside';
  static const String geoOutside = 'outside';

  // Face status
  static const String facePassed = 'passed';
  static const String faceFailed = 'failed';
  static const String faceSkipped = 'skipped';

  // Storage
  static const String storageBucket = 'attendance-proofs';
}

