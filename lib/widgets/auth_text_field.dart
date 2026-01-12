import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/auth_theme.dart';

/// Premium text field with glassmorphism design
class AuthTextField extends StatefulWidget {
  final String label;
  final String? hint;
  final IconData prefixIcon;
  final bool obscureText;
  final TextEditingController controller;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final VoidCallback? onToggleVisibility;
  final bool showToggle;
  final bool enabled;

  const AuthTextField({
    super.key,
    required this.label,
    this.hint,
    required this.prefixIcon,
    this.obscureText = false,
    required this.controller,
    this.validator,
    this.keyboardType,
    this.inputFormatters,
    this.onToggleVisibility,
    this.showToggle = false,
    this.enabled = true,
  });

  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<AuthTextField> {
  bool _isFocused = false;
  bool _obscureText = true;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _obscureText = widget.obscureText;
  }

  void _validate(String value) {
    if (widget.validator != null) {
      setState(() {
        _errorText = widget.validator!(value);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Label
        Padding(
          padding: const EdgeInsets.only(bottom: AuthTheme.spacingSmall),
          child: Text(
            widget.label,
            style: AuthTheme.labelStyle,
          ),
        ),
        
        // Text Field
        Focus(
          onFocusChange: (hasFocus) {
            setState(() {
              _isFocused = hasFocus;
            });
          },
          child: Container(
            height: AuthTheme.textFieldHeight,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AuthTheme.textFieldRadius),
              border: Border.all(
                color: _isFocused
                    ? AuthTheme.textFieldBorderFocused
                    : AuthTheme.textFieldBorder,
                width: _isFocused ? 1.6 : 1.2,
              ),
              color: AuthTheme.textFieldBackground,
              boxShadow: _isFocused
                  ? [
                      BoxShadow(
                        color: AuthTheme.textFieldBorderFocused.withOpacity(0.3),
                        blurRadius: 8,
                        spreadRadius: 0,
                      ),
                    ]
                  : null,
            ),
            child: TextFormField(
              controller: widget.controller,
              obscureText: widget.obscureText && _obscureText,
              keyboardType: widget.keyboardType,
              inputFormatters: widget.inputFormatters,
              enabled: widget.enabled,
              style: TextStyle(
                color: widget.enabled 
                    ? AuthTheme.textPrimary 
                    : AuthTheme.textPrimary.withOpacity(0.5),
                fontSize: 16,
              ),
              decoration: InputDecoration(
                hintText: widget.hint,
                hintStyle: TextStyle(
                  color: AuthTheme.textHint,
                  fontSize: 16,
                ),
                prefixIcon: Icon(
                  widget.prefixIcon,
                  color: _isFocused
                      ? AuthTheme.textPrimary
                      : AuthTheme.textHint,
                  size: 20,
                ),
                suffixIcon: widget.showToggle
                    ? IconButton(
                        icon: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: Icon(
                            _obscureText ? Icons.visibility_off : Icons.visibility,
                            key: ValueKey(_obscureText),
                            color: AuthTheme.textHint,
                            size: 20,
                          ),
                        ),
                        onPressed: () {
                          setState(() {
                            _obscureText = !_obscureText;
                          });
                          widget.onToggleVisibility?.call();
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AuthTheme.spacingMedium,
                  vertical: AuthTheme.spacingMedium,
                ),
              ),
              onChanged: _validate,
              onFieldSubmitted: (_) => _validate(widget.controller.text),
            ),
          ),
        ),
        
        // Error text
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: _errorText != null ? 20 : 0,
          padding: const EdgeInsets.only(
            top: AuthTheme.spacingSmall,
            left: AuthTheme.spacingSmall,
          ),
          child: _errorText != null
              ? Text(
                  _errorText!,
                  style: AuthTheme.errorStyle,
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

