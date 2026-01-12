import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/attendance_profile.dart';
import '../models/attendance_site.dart';
import 'auth_service.dart';
import 'attendance_profile_service.dart';
import 'attendance_site_service.dart';

/// Global application state provider
/// Manages: authentication, user profile, assigned site, role, session
class AppState extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final AttendanceProfileService _profileService = AttendanceProfileService();
  final AttendanceSiteService _siteService = AttendanceSiteService();

  // State
  User? _currentUser;
  AttendanceProfile? _currentProfile;
  AttendanceSite? _assignedSite;
  Session? _currentSession;
  bool _isLoading = false;
  String? _error;

  // Getters
  User? get currentUser => _currentUser;
  AttendanceProfile? get currentProfile => _currentProfile;
  AttendanceSite? get assignedSite => _assignedSite;
  Session? get currentSession => _currentSession;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Computed getters
  bool get isAuthenticated => _currentUser != null;
  bool get hasProfile => _currentProfile != null;
  bool get isAdmin => _currentProfile?.isAdmin ?? false;
  bool get isStudent => _currentProfile?.isStudent ?? false;
  String? get userRole => _currentProfile?.role;
  String? get userId => _currentUser?.id;

  /// Initialize app state
  /// Checks for existing session and loads profile/site
  Future<void> initialize() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _currentUser = _authService.currentUser;
      _currentSession = _authService.currentSession;

      if (_currentUser != null) {
        await _loadProfileAndSite();
      }
    } catch (e) {
      _error = 'Failed to initialize: ${e.toString()}';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Load profile and assigned site for current user
  Future<void> _loadProfileAndSite() async {
    if (_currentUser == null) return;

    try {
      // Load profile
      _currentProfile = await _profileService.getProfileByUserId(_currentUser!.id);

      // Load assigned site if profile exists and has assigned site
      if (_currentProfile != null && _currentProfile!.assignedSiteId != null) {
        _assignedSite = await _siteService.getSiteById(_currentProfile!.assignedSiteId!);
      } else {
        _assignedSite = null;
      }
    } catch (e) {
      _error = 'Failed to load profile: ${e.toString()}';
    }
  }

  /// Sign in with email and password
  /// Automatically loads profile and site on success
  /// Note: Does not set isLoading to avoid showing full-screen loader
  ///       Let the calling screen handle its own loading state
  Future<bool> signIn(String email, String password) async {
    // Don't set isLoading here - let the UI handle loading state
    // This prevents AuthWrapper from showing full-screen loader
    _error = null;
    // Don't notify listeners here to avoid triggering AuthWrapper rebuild

    try {
      // Sign in with Supabase
      _currentUser = await _authService.signInWithEmail(email, password);
      _currentSession = _authService.currentSession;

      // Verify we have a user
      if (_currentUser == null) {
        throw Exception('Sign in failed: User is null');
      }

      // Load profile and site
      await _loadProfileAndSite();

      // Only notify listeners on success (will trigger navigation)
      notifyListeners();
      return true;
    } catch (e) {
      // Parse error and provide user-friendly message
      _error = _parseSignInError(e);
      _currentUser = null;
      _currentProfile = null;
      _assignedSite = null;
      _currentSession = null;
      // Notify listeners so error can be displayed
      notifyListeners();
      return false;
    }
  }

  /// Sign up with email and password
  /// Note: Profile must be created separately via CompleteProfile screen
  Future<bool> signUp(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _currentUser = await _authService.signUpWithEmail(email, password);
      _currentSession = _authService.currentSession;

      // Profile will be null after signup - user needs to complete profile
      _currentProfile = null;
      _assignedSite = null;

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Sign up failed: ${e.toString()}';
      _isLoading = false;
      _currentUser = null;
      _currentProfile = null;
      _assignedSite = null;
      _currentSession = null;
      notifyListeners();
      return false;
    }
  }

  /// Sign out and clear all state
  Future<void> signOut() async {
    _isLoading = true;
    notifyListeners();

    try {
      await _authService.signOut();
      _clearState();
    } catch (e) {
      _error = 'Sign out failed: ${e.toString()}';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Clear all state
  void _clearState() {
    _currentUser = null;
    _currentProfile = null;
    _assignedSite = null;
    _currentSession = null;
    _error = null;
  }

  /// Refresh profile and site
  /// Useful after profile updates
  Future<void> refreshProfileAndSite() async {
    if (_currentUser == null) return;

    _isLoading = true;
    notifyListeners();

    try {
      await _loadProfileAndSite();
    } catch (e) {
      _error = 'Failed to refresh: ${e.toString()}';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Create or update profile
  /// Automatically refreshes profile and site after creation
  Future<bool> saveProfile({
    required String name,
    required String role,
    String? assignedSiteId,
  }) async {
    if (_currentUser == null) {
      _error = 'No user logged in';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final profileExists = await _profileService.profileExists(_currentUser!.id);

      if (profileExists) {
        // Update existing profile
        _currentProfile = await _profileService.updateProfile(
          userId: _currentUser!.id,
          name: name,
          role: role,
          assignedSiteId: assignedSiteId,
        );
      } else {
        // Create new profile
        _currentProfile = await _profileService.createProfile(
          userId: _currentUser!.id,
          name: name,
          role: role,
          assignedSiteId: assignedSiteId,
        );
      }

      // Load assigned site if site ID is provided
      if (_currentProfile!.assignedSiteId != null) {
        _assignedSite = await _siteService.getSiteById(_currentProfile!.assignedSiteId!);
      } else {
        _assignedSite = null;
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to save profile: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Update assigned site
  Future<void> updateAssignedSite(String? siteId) async {
    if (_currentUser == null || _currentProfile == null) return;

    _isLoading = true;
    notifyListeners();

    try {
      _currentProfile = await _profileService.updateProfile(
        userId: _currentUser!.id,
        assignedSiteId: siteId,
      );

      if (siteId != null) {
        _assignedSite = await _siteService.getSiteById(siteId);
      } else {
        _assignedSite = null;
      }
    } catch (e) {
      _error = 'Failed to update site: ${e.toString()}';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// Parse sign-in error and return user-friendly message
  String _parseSignInError(dynamic error) {
    final errorString = error.toString().toLowerCase();
    
    // Check for invalid credentials
    if (errorString.contains('invalid login credentials') ||
        errorString.contains('invalid credentials') ||
        errorString.contains('email or password is incorrect') ||
        errorString.contains('wrong password') ||
        errorString.contains('incorrect password')) {
      return 'Wrong password. Please check your password and try again.';
    }
    
    // Check for user not found
    if (errorString.contains('user not found') ||
        errorString.contains('email not found') ||
        errorString.contains('no user found') ||
        errorString.contains('user does not exist')) {
      return 'Account does not exist. Please check your email address or sign up for a new account.';
    }
    
    // Check for email not confirmed
    if (errorString.contains('email not confirmed') ||
        errorString.contains('email not verified') ||
        errorString.contains('confirm your email')) {
      return 'Please confirm your email address before signing in. Check your inbox for the confirmation link.';
    }
    
    // Check for network/connection issues
    if (errorString.contains('network') ||
        errorString.contains('connection') ||
        errorString.contains('timeout') ||
        errorString.contains('failed host lookup')) {
      return 'Network error. Please check your internet connection and try again.';
    }
    
    // Check for too many requests
    if (errorString.contains('too many requests') ||
        errorString.contains('rate limit')) {
      return 'Too many sign-in attempts. Please wait a few minutes and try again.';
    }
    
    // Generic error message
    return 'Sign in failed. Please check your email and password, or try again later.';
  }
}

