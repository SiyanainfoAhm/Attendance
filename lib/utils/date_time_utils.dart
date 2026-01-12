import 'package:intl/intl.dart';

/// Utility class for date and time formatting
/// Converts UTC times to IST (Indian Standard Time) and formats in 12-hour format
class DateTimeUtils {
  /// IST timezone offset: UTC+5:30
  static const Duration istOffset = Duration(hours: 5, minutes: 30);

  /// Convert UTC DateTime to IST (Indian Standard Time)
  static DateTime toIST(DateTime utcDateTime) {
    // Ensure the DateTime is in UTC
    final utc = utcDateTime.isUtc ? utcDateTime : utcDateTime.toUtc();
    return utc.add(istOffset);
  }

  /// Format time in 12-hour format with AM/PM (IST)
  /// Example: "05:30:45 PM"
  static String formatTime12Hour(DateTime utcDateTime) {
    final istTime = toIST(utcDateTime);
    return DateFormat('hh:mm:ss a', 'en_US').format(istTime);
  }

  /// Format time in 12-hour format without seconds (IST)
  /// Example: "05:30 PM"
  static String formatTime12HourShort(DateTime utcDateTime) {
    final istTime = toIST(utcDateTime);
    return DateFormat('hh:mm a', 'en_US').format(istTime);
  }

  /// Format date in readable format (IST)
  /// Example: "Jan 06, 2026"
  static String formatDate(DateTime utcDateTime) {
    final istTime = toIST(utcDateTime);
    return DateFormat('MMM dd, yyyy').format(istTime);
  }

  /// Format date and time together in 12-hour format (IST)
  /// Example: "Jan 06, 2026 at 05:30:45 PM"
  static String formatDateTime(DateTime utcDateTime) {
    final istTime = toIST(utcDateTime);
    return DateFormat('MMM dd, yyyy \'at\' hh:mm:ss a', 'en_US').format(istTime);
  }

  /// Format date and time together in short format (IST)
  /// Example: "Jan 06, 2026 • 05:30 PM"
  static String formatDateTimeShort(DateTime utcDateTime) {
    final istTime = toIST(utcDateTime);
    return DateFormat('MMM dd, yyyy • hh:mm a', 'en_US').format(istTime);
  }

  /// Parse UTC string and convert to IST DateTime
  static DateTime parseToIST(String utcString) {
    // Parse as UTC explicitly
    final utcDateTime = DateTime.parse(utcString).toUtc();
    return toIST(utcDateTime);
  }
}

