import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../widgets/auth_background.dart';
import '../../widgets/auth_card.dart';
import '../../widgets/auth_text_field.dart';
import '../../widgets/primary_button.dart';
import '../../theme/auth_theme.dart';
import '../../services/app_state.dart';
import 'forgot_password_screen.dart';

/// Premium authentication screen with glassmorphism design
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    // Pre-populate demo credentials
    _emailController.text = 'test@attendance.com';
    _passwordController.text = 'Admin@123';
    // Listen to form changes for validation
    _emailController.addListener(_onFormChanged);
    _passwordController.addListener(_onFormChanged);
  }

  void _onFormChanged() {
    if (mounted) {
      // Clear error message when user starts typing
      if (_errorMessage != null) {
        setState(() {
          _errorMessage = null;
        });
      } else {
      setState(() {}); // Trigger rebuild to update button state
      }
    }
  }

  @override
  void dispose() {
    _emailController.removeListener(_onFormChanged);
    _passwordController.removeListener(_onFormChanged);
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool _isFormValid() {
    if (_emailController.text.isEmpty ||
        !_emailController.text.contains('@')) {
      return false;
    }
    if (_passwordController.text.length < 6) {
      return false;
    }
    return true;
  }

  Future<void> _onSignIn() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_isFormValid()) return;

    // Clear any previous error
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final appState = Provider.of<AppState>(context, listen: false);
      final success = await appState.signIn(
        _emailController.text.trim(),
        _passwordController.text,
      );

      // Always stop loading
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }

      // Handle error - show message and stay on screen
      if (!success && mounted) {
        // Get error message from appState
        final errorMessage = appState.error ?? 'Sign in failed. Please check your credentials.';
        
        // Store error in state for persistent UI display
        setState(() {
          _errorMessage = errorMessage;
        });
        
        // Also show SnackBar for immediate feedback
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(16),
          ),
        );
      }
      // If successful, AuthWrapper will automatically navigate (no need to do anything)
    } catch (e) {
      if (mounted) {
        final errorText = 'Error: ${e.toString()}';
        setState(() {
          _isLoading = false;
          _errorMessage = errorText;
        });
        
        // Show error message
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorText),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(16),
          ),
        );
      }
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

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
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
                        'Attendance Demo',
                        style: AuthTheme.titleStyle,
                        textAlign: TextAlign.center,
                      ),
                      
                      const SizedBox(height: AuthTheme.spacingSmall),
                      
                      // Subtitle
                      const Text(
                        'Welcome back! Sign in to continue',
                        style: AuthTheme.subtitleStyle,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                      ),
                      
                      const SizedBox(height: AuthTheme.spacingXLarge),
                      
                      // Email Field
                      AuthTextField(
                        label: 'Email Address',
                        hint: 'Enter your email',
                        prefixIcon: Icons.email_outlined,
                        controller: _emailController,
                        validator: _validateEmail,
                        keyboardType: TextInputType.emailAddress,
                      ),
                      
                      const SizedBox(height: AuthTheme.spacingLarge),
                      
                      // Password Field
                      AuthTextField(
                        label: 'Password',
                        hint: 'Enter your password',
                        prefixIcon: Icons.lock_outline,
                        obscureText: true,
                        controller: _passwordController,
                        validator: _validatePassword,
                        showToggle: true,
                      ),
                      
                      const SizedBox(height: AuthTheme.spacingLarge),
                      
                      // Error Message Display
                      if (_errorMessage != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.red.shade300),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.error_outline, color: Colors.red.shade700, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _errorMessage!,
                                  style: TextStyle(
                                    color: Colors.red.shade700,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AuthTheme.spacingLarge),
                      ],
                      
                      // Forgot Password
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const ForgotPasswordScreen(),
                              ),
                            );
                          },
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AuthTheme.spacingSmall,
                              vertical: AuthTheme.spacingSmall,
                            ),
                          ),
                          child: const Text(
                            'Forgot password?',
                            style: TextStyle(
                              color: AuthTheme.textSecondary,
                              fontSize: 14,
                              decoration: TextDecoration.underline,
                              decorationColor: AuthTheme.textSecondary,
                            ),
                          ),
                        ),
                      ),
                      
                      const SizedBox(height: AuthTheme.spacingMedium),
                      
                      // Primary Button
                      PrimaryButton(
                        text: 'Sign In',
                        onPressed: _isFormValid() ? _onSignIn : null,
                        isLoading: _isLoading,
                        isEnabled: _isFormValid(),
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

