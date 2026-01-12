import 'package:flutter/material.dart';
import '../config/supabase_config.dart';

class InitScreen extends StatelessWidget {
  const InitScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 24),
              const Text(
                'Supabase Not Configured',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              const Text(
                'Please set SUPABASE_URL and SUPABASE_ANON_KEY in lib/main.dart',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              const Text(
                'Steps:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text('1. Open lib/main.dart'),
              const Text('2. Replace YOUR_SUPABASE_URL with your project URL'),
              const Text('3. Replace YOUR_SUPABASE_ANON_KEY with your anon key'),
              const Text('4. Restart the app'),
            ],
          ),
        ),
      ),
    );
  }
}

