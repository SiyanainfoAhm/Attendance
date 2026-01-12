import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/app_state.dart';
import '../services/auth_service.dart';
import '../services/attendance_profile_service.dart';
import '../services/attendance_site_service.dart';
import '../services/user_admin_service.dart';
import '../models/attendance_profile.dart';
import '../models/attendance_site.dart';
import '../utils/constants.dart';

class AddEditUserScreen extends StatefulWidget {
  final AttendanceProfile? user; // If provided, we're editing; otherwise, creating

  const AddEditUserScreen({
    super.key,
    this.user,
  });

  @override
  State<AddEditUserScreen> createState() => _AddEditUserScreenState();
}

class _AddEditUserScreenState extends State<AddEditUserScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String _selectedRole = AppConstants.roleStudent;
  bool _isActive = true;
  bool _isLoading = false;
  String? _error;

  String? _selectedSiteId;
  List<AttendanceSite> _sites = [];
  bool _isLoadingSites = true;
  bool _isLoadingData = true; // Overall loading state
  
  // Custom validation errors for password fields (only validate on typing, not on focus)
  String? _passwordError;
  String? _confirmPasswordError;

  final AuthService _authService = AuthService();
  final AttendanceProfileService _profileService = AttendanceProfileService();
  final AttendanceSiteService _siteService = AttendanceSiteService();
  final UserAdminService _userAdminService = UserAdminService();

  bool get _isEditMode => widget.user != null;

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }
  
  // Custom password validation (only on typing, not on focus)
  void _validatePasswordOnChange(String value) {
    setState(() {
      if (value.isEmpty) {
        _passwordError = null; // Don't show error until user starts typing
      } else if (value.length < 6) {
        _passwordError = 'Password must be at least 6 characters';
      } else if (!value.contains(RegExp(r'[A-Z]'))) {
        _passwordError = 'Password must contain at least 1 uppercase letter';
      } else if (!value.contains(RegExp(r'[a-z]'))) {
        _passwordError = 'Password must contain at least 1 lowercase letter';
      } else if (!value.contains(RegExp(r'[0-9]'))) {
        _passwordError = 'Password must contain at least 1 number';
      } else if (!value.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) {
        _passwordError = 'Password must contain at least 1 special character (!@#\$%^&*(),.?":{}|<>)';
      } else {
        _passwordError = null;
      }
      // Re-validate confirm password when password changes
      _validateConfirmPasswordOnChange(_confirmPasswordController.text);
    });
  }
  
  // Custom confirm password validation (only on typing, not on focus)
  void _validateConfirmPasswordOnChange(String value) {
    setState(() {
      if (value.isEmpty) {
        _confirmPasswordError = null; // Don't show error until user starts typing
      } else if (value != _passwordController.text) {
        // Compare passwords exactly as done in login screen (direct string comparison)
        // Login screen uses: _passwordController.text (no trimming for passwords)
        _confirmPasswordError = 'Passwords do not match';
      } else {
        _confirmPasswordError = null;
      }
    });
  }

  Future<void> _loadAllData() async {
    setState(() {
      _isLoadingData = true;
      _isLoadingSites = true;
    });

    try {
      // Use RPC function to get all data in one call (much faster)
      final userId = _isEditMode ? widget.user!.userId : null;
      final formData = await _siteService.getUserFormData(userId: userId);

      // Parse sites
      final sitesJson = formData['sites'] as List<dynamic>? ?? [];
      final sites = sitesJson
          .map((json) => AttendanceSite.fromJson(json as Map<String, dynamic>))
          .toList();

      // Set user details if in edit mode
      if (_isEditMode) {
        _nameController.text = widget.user!.name;
        _selectedRole = widget.user!.role;
        _isActive = widget.user!.isActive;
        _selectedSiteId = widget.user!.assignedSiteId;

        // Set email if available
        final email = formData['user_email'] as String?;
        if (email != null) {
          _emailController.text = email;
        }
      }

      if (mounted) {
        setState(() {
          _sites = sites;
          _isLoadingSites = false;
          _isLoadingData = false;
        });
      }
    } catch (e) {
      print('Error loading form data: $e');
      // Fallback: try loading sites the old way
      try {
        final sites = await _siteService.getActiveSites();
        if (_isEditMode) {
          _nameController.text = widget.user!.name;
          _selectedRole = widget.user!.role;
          _isActive = widget.user!.isActive;
          _selectedSiteId = widget.user!.assignedSiteId;
        }
        if (mounted) {
          setState(() {
            _sites = sites;
            _isLoadingSites = false;
            _isLoadingData = false;
          });
        }
      } catch (fallbackError) {
        print('Fallback loading also failed: $fallbackError');
        if (mounted) {
          setState(() {
            _isLoadingSites = false;
            _isLoadingData = false;
          });
        }
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    // Validate password fields manually (custom validation)
    if (!_isEditMode) {
      // Validate password field
      _validatePasswordOnChange(_passwordController.text);
      // Validate confirm password field
      _validateConfirmPasswordOnChange(_confirmPasswordController.text);
      
      // Check if there are any password errors
      if (_passwordError != null || _confirmPasswordError != null) {
        return; // Don't submit if there are validation errors
      }
      
      // Final check: ensure passwords are not empty and match
      if (_passwordController.text.isEmpty) {
        setState(() {
          _passwordError = 'Please enter a password';
        });
        return;
      }
      if (_confirmPasswordController.text.isEmpty) {
        setState(() {
          _confirmPasswordError = 'Please confirm the password';
        });
        return;
      }
      // Compare passwords exactly as done in login screen (direct string comparison)
      if (_confirmPasswordController.text != _passwordController.text) {
        setState(() {
          _confirmPasswordError = 'Passwords do not match';
        });
        return;
      }
    }
    
    // Validate all other fields (including dropdowns via FormField validators)
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      if (_isEditMode) {
        // Update existing user
        await _profileService.updateProfile(
          userId: widget.user!.userId,
          name: _nameController.text.trim(),
          role: _selectedRole!,
          assignedSiteId: _selectedSiteId,
          isActive: _isActive,
        );

        // If updating the current logged-in user, refresh AppState
        final appState = Provider.of<AppState>(context, listen: false);
        if (appState.userId == widget.user!.userId) {
          await appState.refreshProfileAndSite();
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('User updated successfully'),
              backgroundColor: Colors.green,
            ),
          );
          // Pop back to Users screen (UsersScreen will refresh on result == true)
          Navigator.pop(context, true); // Return true to indicate success
        }
      } else {
        // Create new user
        final email = _emailController.text.trim();
        final password = _passwordController.text;

        // Sign up the user
        final user = await _authService.signUpWithEmail(email, password);

        // Check if profile already exists (trigger may have created it automatically)
        final profileExists = await _profileService.profileExists(user.id);
        
        if (profileExists) {
          // Profile exists (created by trigger), so update it with admin-provided values
          await _profileService.updateProfile(
            userId: user.id,
            name: _nameController.text.trim(),
            role: _selectedRole!,
            assignedSiteId: _selectedSiteId,
            isActive: _isActive,
          );
        } else {
          // Profile doesn't exist, create it with admin-provided values
          await _profileService.createProfile(
            userId: user.id,
            name: _nameController.text.trim(),
            role: _selectedRole!,
            assignedSiteId: _selectedSiteId,
            isActive: _isActive,
          );
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('User created successfully'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true); // Return true to indicate success
        }
      }
    } catch (e) {
      String errorMessage = e.toString().replaceAll('Exception: ', '');
      
      // Handle specific error cases
      if (errorMessage.contains('duplicate key') || 
          errorMessage.contains('already exists') ||
          errorMessage.contains('23505')) {
        errorMessage = 'User with this email already exists. Please use a different email.';
      } else if (errorMessage.contains('User already registered') ||
                 errorMessage.contains('email already registered')) {
        errorMessage = 'This email is already registered. Please use a different email.';
      }
      
      setState(() {
        _error = errorMessage;
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Edit User' : 'Add User'),
      ),
      body: _isLoadingData
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text(
                    'Loading user data...',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
              // Name field
              TextFormField(
                controller: _nameController,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                decoration: InputDecoration(
                  labelText: 'Name *',
                  labelStyle: TextStyle(fontSize: 15, color: Colors.grey[700]),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey[300]!),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey[300]!),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Theme.of(context).primaryColor, width: 2),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.red),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.red, width: 2),
                  ),
                  filled: true,
                  fillColor: Colors.grey[50],
                  prefixIcon: Icon(Icons.person, color: Colors.grey[600]),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Email field
              if (_isEditMode)
                // Read-only email in edit mode
                TextFormField(
                  controller: _emailController,
                  enabled: false, // Read-only
                  keyboardType: TextInputType.emailAddress,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  decoration: InputDecoration(
                    labelText: 'Email',
                    labelStyle: TextStyle(fontSize: 15, color: Colors.grey[700]),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    disabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    filled: true,
                    fillColor: Colors.grey[100],
                    prefixIcon: Icon(Icons.email, color: Colors.grey[600]),
                    helperText: 'Email cannot be changed',
                    helperStyle: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  ),
                )
              else
                // Editable email for new users
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  decoration: InputDecoration(
                    labelText: 'Email *',
                    labelStyle: TextStyle(fontSize: 15, color: Colors.grey[700]),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Theme.of(context).primaryColor, width: 2),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.red),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.red, width: 2),
                    ),
                    filled: true,
                    fillColor: Colors.grey[50],
                    prefixIcon: Icon(Icons.email, color: Colors.grey[600]),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter an email';
                    }
                    if (!value.contains('@')) {
                      return 'Please enter a valid email';
                    }
                    return null;
                  },
                ),
              const SizedBox(height: 16),

              // Password fields (only for new users)
              if (!_isEditMode) ...[
                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  decoration: InputDecoration(
                    labelText: 'Password *',
                    labelStyle: TextStyle(fontSize: 15, color: Colors.grey[700]),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Theme.of(context).primaryColor, width: 2),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.red),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.red, width: 2),
                    ),
                    filled: true,
                    fillColor: Colors.grey[50],
                    prefixIcon: Icon(Icons.lock, color: Colors.grey[600]),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    helperText: 'Min 6 chars, 1 upper, 1 lower, 1 number, 1 special',
                    helperStyle: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    errorText: _passwordError,
                  ),
                  // Custom validation - only validate on typing, not on focus
                  onChanged: _validatePasswordOnChange,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _confirmPasswordController,
                  obscureText: true,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  decoration: InputDecoration(
                    labelText: 'Confirm Password *',
                    labelStyle: TextStyle(fontSize: 15, color: Colors.grey[700]),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Theme.of(context).primaryColor, width: 2),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.red),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.red, width: 2),
                    ),
                    filled: true,
                    fillColor: Colors.grey[50],
                    prefixIcon: Icon(Icons.lock_outline, color: Colors.grey[600]),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    errorText: _confirmPasswordError,
                  ),
                  // Custom validation - only validate on typing, not on focus
                  onChanged: _validateConfirmPasswordOnChange,
                ),
                const SizedBox(height: 16),
              ],

              // Role dropdown
              DropdownButtonFormField<String>(
                value: _selectedRole,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: Colors.black87),
                decoration: InputDecoration(
                  labelText: 'Role *',
                  labelStyle: TextStyle(fontSize: 15, color: Colors.grey[700]),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey[300]!),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey[300]!),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Theme.of(context).primaryColor, width: 2),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.red),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.red, width: 2),
                  ),
                  filled: true,
                  fillColor: Colors.grey[50],
                  prefixIcon: Icon(Icons.group, color: Colors.grey[600]),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                ),
                dropdownColor: Colors.white,
                borderRadius: BorderRadius.circular(12),
                items: [
                  DropdownMenuItem(
                    value: AppConstants.roleStudent,
                    child: const Text('Student', style: TextStyle(fontWeight: FontWeight.w500)),
                  ),
                  DropdownMenuItem(
                    value: AppConstants.roleAdmin,
                    child: const Text('Admin', style: TextStyle(fontWeight: FontWeight.w500)),
                  ),
                ],
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please select a role';
                  }
                  return null;
                },
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedRole = value;
                      _error = null; // Clear error when user selects a role
                    });
                  }
                },
              ),
              const SizedBox(height: 16),

              // Site dropdown
              DropdownButtonFormField<String>(
                      value: _selectedSiteId,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: Colors.black87),
                      decoration: InputDecoration(
                        labelText: 'Site *',
                        labelStyle: TextStyle(fontSize: 15, color: Colors.grey[700]),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey[300]!),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey[300]!),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Theme.of(context).primaryColor, width: 2),
                        ),
                        errorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Colors.red),
                        ),
                        focusedErrorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Colors.red, width: 2),
                        ),
                        filled: true,
                        fillColor: Colors.grey[50],
                        prefixIcon: Icon(Icons.location_on, color: Colors.grey[600]),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      ),
                      dropdownColor: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      items: _sites.map((site) {
                        return DropdownMenuItem<String>(
                          value: site.id,
                          child: Text(site.name, style: const TextStyle(fontWeight: FontWeight.w500)),
                        );
                      }).toList(),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please select a site';
                        }
                        return null;
                      },
                      onChanged: (value) {
                        setState(() {
                          _selectedSiteId = value;
                          _error = null; // Clear error when user selects a site
                        });
                      },
                    ),
              const SizedBox(height: 16),

              // Active/Inactive switch (only show when editing existing user)
              // New users are always created as active
              if (_isEditMode) ...[
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[200]!),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.1),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: SwitchListTile(
                    title: const Text(
                      'Active Status',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                    ),
                    subtitle: Text(
                      _isActive
                          ? 'User can access the system'
                          : 'User is inactive and cannot access the system',
                      style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                    ),
                    value: _isActive,
                    onChanged: (value) {
                      setState(() {
                        _isActive = value;
                      });
                    },
                    secondary: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _isActive ? Colors.green.shade50 : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        _isActive ? Icons.check_circle : Icons.cancel,
                        color: _isActive ? Colors.green.shade700 : Colors.grey.shade600,
                        size: 24,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              const SizedBox(height: 8),

              // Error message
              if (_error != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: Colors.red.shade700),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _error!,
                          style: TextStyle(color: Colors.red.shade700),
                        ),
                      ),
                    ],
                  ),
                ),
              if (_error != null) const SizedBox(height: 16),

              // Submit button
              ElevatedButton(
                onPressed: _isLoading ? null : _submit,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  backgroundColor: Theme.of(context).primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 4,
                  shadowColor: Theme.of(context).primaryColor.withOpacity(0.3),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _isEditMode ? Icons.update : Icons.person_add,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _isEditMode ? 'Update User' : 'Create User',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

