/// Model for attendance_profiles table
/// Maps to: attendance_profiles
class AttendanceProfile {
  /// Primary key - references auth.users(id)
  final String userId;

  /// User's display name
  final String name;

  /// User role: 'admin' or 'student'
  final String role;

  /// Optional assigned site ID - references attendance_sites(id)
  final String? assignedSiteId;

  /// Whether the user is active
  final bool isActive;

  /// Profile creation timestamp
  final DateTime createdAt;

  /// Profile last update timestamp
  final DateTime updatedAt;

  AttendanceProfile({
    required this.userId,
    required this.name,
    required this.role,
    this.assignedSiteId,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Check if user is admin
  bool get isAdmin => role == 'admin';

  /// Check if user is student
  bool get isStudent => role == 'student';

  /// Create AttendanceProfile from JSON map
  /// Handles null safety and type conversions
  factory AttendanceProfile.fromJson(Map<String, dynamic> json) {
    return AttendanceProfile(
      userId: json['user_id'] as String,
      name: json['name'] as String,
      role: json['role'] as String,
      assignedSiteId: json['assigned_site_id'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  /// Convert AttendanceProfile to JSON map
  /// Includes all fields for database operations
  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'name': name,
      'role': role,
      if (assignedSiteId != null) 'assigned_site_id': assignedSiteId,
      'is_active': isActive,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  /// Create a copy with updated fields
  AttendanceProfile copyWith({
    String? userId,
    String? name,
    String? role,
    String? assignedSiteId,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AttendanceProfile(
      userId: userId ?? this.userId,
      name: name ?? this.name,
      role: role ?? this.role,
      assignedSiteId: assignedSiteId ?? this.assignedSiteId,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() {
    return 'AttendanceProfile(userId: $userId, name: $name, role: $role, assignedSiteId: $assignedSiteId)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AttendanceProfile && other.userId == userId;
  }

  @override
  int get hashCode => userId.hashCode;
}

