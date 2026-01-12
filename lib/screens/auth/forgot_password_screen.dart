import 'package:flutter/material.dart';
import '../../widgets/auth_background.dart';
import '../../widgets/auth_card.dart';
import '../../widgets/auth_text_field.dart';
import '../../widgets/primary_button.dart';
import '../../theme/auth_theme.dart';
import '../../services/auth_service.dart';

/// Forgot password screen with email verification and passkey
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passkeyController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  
  final _authService = AuthService();
  
  bool _isLoading = false;
  bool _emailVerified = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    // Add listeners to update button state when text changes
    _emailController.addListener(_onFormChanged);
    _passkeyController.addListener(_onFormChanged);
    _newPasswordController.addListener(_onFormChanged);
    _confirmPasswordController.addListener(_onFormChanged);
  }

  void _onFormChanged() {
    if (mounted) {
      setState(() {}); // Trigger rebuild to update button state
    }
  }

  @override
  void dispose() {
    _emailController.removeListener(_onFormChanged);
    _passkeyController.removeListener(_onFormChanged);
    _newPasswordController.removeListener(_onFormChanged);
    _confirmPasswordController.removeListener(_onFormChanged);
    _emailController.dispose();
    _passkeyController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  bool _isFormValid() {
    if (!_emailVerified) {
      return _emailController.text.isNotEmpty &&
          _emailController.text.contains('@');
    } else {
      return _passkeyController.text.isNotEmpty &&
          _newPasswordController.text.length >= 6 &&
          _newPasswordController.text == _confirmPasswordController.text;
    }
  }

  Future<void> _verifyEmail() async {
    if (!_formKey.currentState!.validate()) return;
    if (_emailController.text.isEmpty || !_emailController.text.contains('@')) {
      setState(() {
        _errorMessage = 'Please enter a valid email address';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final emailExists = await _authService.checkEmailExists(
        _emailController.text.trim(),
      );

      if (emailExists) {
        setState(() {
          _emailVerified = true;
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = 'Email not found. Please check and try again.';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error verifying email: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  Future<void> _resetPassword() async {
    // Validate password fields manually (custom validation)
    if (_newPasswordController.text.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter a new password';
      });
      return;
    }
    if (_newPasswordController.text.length < 6) {
      setState(() {
        _errorMessage = 'Password must be at least 6 characters';
      });
      return;
    }
    if (_confirmPasswordController.text.isEmpty) {
      setState(() {
        _errorMessage = 'Please confirm your password';
      });
      return;
    }
    // Compare passwords exactly as done in login screen (direct string comparison)
    if (_confirmPasswordController.text != _newPasswordController.text) {
      setState(() {
        _errorMessage = 'Passwords do not match';
      });
      return;
    }
    
    if (!_formKey.currentState!.validate()) return;
    if (!_isFormValid()) return;

    // Verify passkey
    if (_passkeyController.text.trim() != '1111') {
      setState(() {
        _errorMessage = 'Invalid passkey. Please enter the correct passkey.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final success = await _authService.resetPassword(
        _emailController.text.trim(),
        _newPasswordController.text,
      );

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Password reset successfully! You can now sign in.'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
        Navigator.pop(context);
      } else {
        setState(() {
          _errorMessage = 'Failed to reset password. Please try again.';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        final errorStr = e.toString();
        if (errorStr.contains('service role key') || errorStr.contains('not configured')) {
          _errorMessage = 'Password reset requires service role key configuration.\n\n'
              'To enable password reset:\n'
              '1. Go to Supabase Dashboard → Settings → API\n'
              '2. Copy your "service_role" key\n'
              '3. Add it in lib/main.dart:\n'
              '   SupabaseConfig.serviceRoleKey = \'your_key_here\';\n\n'
              'Note: Keep this key secure and never commit it to version control.';
        } else {
          _errorMessage = 'Error resetting password: ${e.toString()}';
        }
        _isLoading = false;
      });
    }
  }

  String? _validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email is required';
    }
    if (!value.contains('@')) {
      return 'Invalid email address';
    }
    return null;
  }

  String? _validatePasskey(String? value) {
    if (value == null || value.isEmpty) {
      return 'Passkey is required';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    // Custom validation - only validate when typing, not on focus
    if (value == null || value.isEmpty) {
      return null; // Don't show error until user starts typing
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    // Custom validation - only validate when typing, not on focus
    if (value == null || value.isEmpty) {
      return null; // Don't show error until user starts typing
    }
    // Compare passwords exactly as done in login screen (direct string comparison)
    // Login screen uses: _passwordController.text (no trimming for passwords)
    if (value != _newPasswordController.text) {
      return 'Passwords do not match';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AuthBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                vertical: AuthTheme.spacingXLarge,
              ),
              child: AuthCard(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Title
                      const Text(
                        'Reset Password',
                        style: AuthTheme.titleStyle,
                        textAlign: TextAlign.center,
                      ),
                      
                      const SizedBox(height: AuthTheme.spacingSmall),
                      
                      // Subtitle
                      Text(
                        _emailVerified
                            ? 'Enter passkey and new password'
                            : 'Enter your email to verify',
                        style: AuthTheme.subtitleStyle,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                      ),
                      
                      const SizedBox(height: AuthTheme.spacingXLarge),
                      
                      // Email Field (always shown)
                      AuthTextField(
                        label: 'Email Address',
                        hint: 'Enter your email',
                        prefixIcon: Icons.email_outlined,
                        controller: _emailController,
                        validator: _validateEmail,
                        keyboardType: TextInputType.emailAddress,
                        enabled: !_emailVerified,
                      ),
                      
                      const SizedBox(height: AuthTheme.spacingLarge),
                      
                      // Show passkey and password fields only after email is verified
                      if (_emailVerified) ...[
                        // Passkey Field
                        AuthTextField(
                          label: 'Passkey',
                          hint: 'Enter passkey (1111)',
                          prefixIcon: Icons.key_outlined,
                          controller: _passkeyController,
                          validator: _validatePasskey,
                          keyboardType: TextInputType.number,
                          obscureText: true,
                        ),
                        
                        const SizedBox(height: AuthTheme.spacingLarge),
                        
                        // New Password Field
                        AuthTextField(
                          label: 'New Password',
                          hint: 'Enter new password',
                          prefixIcon: Icons.lock_outline,
                          obscureText: true,
                          controller: _newPasswordController,
                          validator: _validatePassword,
                          showToggle: true,
                        ),
                        
                        const SizedBox(height: AuthTheme.spacingLarge),
                        
                        // Confirm Password Field
                        AuthTextField(
                          label: 'Confirm Password',
                          hint: 'Confirm new password',
                          prefixIcon: Icons.lock_outline,
                          obscureText: true,
                          controller: _confirmPasswordController,
                          validator: _validateConfirmPassword,
                          showToggle: true,
                        ),
                        
                        const SizedBox(height: AuthTheme.spacingLarge),
                      ],
                      
                      // Error Message
                      if (_errorMessage != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.red.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.red.withOpacity(0.3)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.error_outline, color: Colors.red, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _errorMessage!,
                                  style: const TextStyle(
                                    color: Colors.red,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AuthTheme.spacingLarge),
                      ],
                      
                      // Primary Button
                      PrimaryButton(
                        text: _emailVerified ? 'Reset Password' : 'Verify Email',
                        onPressed: _isFormValid() && !_isLoading
                            ? (_emailVerified ? _resetPassword : _verifyEmail)
                            : null,
                        isLoading: _isLoading,
                        isEnabled: _isFormValid() && !_isLoading,
                      ),
                      
                      const SizedBox(height: AuthTheme.spacingMedium),
                      
                      // Back to Sign In
                      TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        child: const Text(
                          'Back to Sign In',
                          style: TextStyle(
                            color: AuthTheme.textSecondary,
                            fontSize: 14,
                            decoration: TextDecoration.underline,
                            decorationColor: AuthTheme.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

