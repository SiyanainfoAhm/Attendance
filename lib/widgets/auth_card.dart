import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/auth_theme.dart';

/// Glassmorphism card container
class AuthCard extends StatelessWidget {
  final Widget child;

  const AuthCard({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AuthTheme.spacingLarge),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AuthTheme.cardRadius),
        border: Border.all(
          color: AuthTheme.glassBorder,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.18),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AuthTheme.cardRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: AuthTheme.glassBlur,
            sigmaY: AuthTheme.glassBlur,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: AuthTheme.glassBackground,
              borderRadius: BorderRadius.circular(AuthTheme.cardRadius),
            ),
            padding: const EdgeInsets.all(AuthTheme.spacingXLarge),
            child: child,
          ),
        ),
      ),
    );
  }
}

