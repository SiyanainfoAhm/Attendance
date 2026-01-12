import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'config/supabase_config.dart';
import 'services/app_state.dart';
import 'services/hive_init.dart';
import 'providers/attendance_provider.dart';
import 'providers/admin_provider.dart';
import 'screens/auth/auth_screen.dart';
import 'screens/login_screen.dart';
import 'screens/employee_home_screen.dart'; // Note: File name unchanged, but class is StudentHomeScreen
import 'screens/admin_main_screen.dart';
import 'screens/init_screen.dart';
import 'screens/complete_profile_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // TODO: Set your Supabase credentials here
  // Get these from your Supabase project settings:
  // 1. Project URL -> Settings -> API -> Project URL
  // 2. anon/public key -> Settings -> API -> Project API keys -> anon public
  // 3. service_role key (optional, for password reset) -> Settings -> API -> Project API keys -> service_role
  
  // Replace these with your actual Supabase credentials:
  SupabaseConfig.supabaseUrl = 'https://fvveqziyusjgqejowkfp.supabase.co';
  SupabaseConfig.supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImZ2dmVxeml5dXNqZ3Flam93a2ZwIiwicm9sZSI6ImFub24iLCJpYXQiOjE3MTU5MzY5MDUsImV4cCI6MjAzMTUxMjkwNX0.71R7B0aqK7MvAppN-Bytj56VvKPeUFRGRyjKbZH0BBw';
  
  // IMPORTANT: For password reset to work, uncomment and set your service role key below
  // Get it from: Supabase Dashboard → Settings → API → Project API keys → service_role
  // WARNING: Never commit the service role key to version control!
  SupabaseConfig.serviceRoleKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImZ2dmVxeml5dXNqZ3Flam93a2ZwIiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTcxNTkzNjkwNSwiZXhwIjoyMDMxNTEyOTA1fQ.Q8R853oWKNIiOKiHPke8tYxI2hgQZ2xwKNg708Dl7Bg';
  
  // Debug: Verify service role key is set
  print('🔑 Service Role Key Status: ${SupabaseConfig.serviceRoleKey != null && SupabaseConfig.serviceRoleKey!.isNotEmpty ? "SET (${SupabaseConfig.serviceRoleKey!.substring(0, 20)}...)" : "NOT SET"}');
  
  // Initialize Hive for offline storage
  try {
    await HiveInit.initialize();
    print('Hive initialized successfully');
  } catch (e) {
    print('Hive initialization error: $e');
    // Don't throw - offline features will fail gracefully
  }
  
  // Initialize Supabase
  try {
    await SupabaseConfig.initialize();
    print('Supabase initialized successfully');
  } catch (e) {
    // If credentials are not set, app will show error
    print('Supabase initialization error: $e');
    print('Please set SUPABASE_URL and SUPABASE_ANON_KEY in lib/main.dart');
    // Don't throw - let the UI handle showing the error screen
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Check if Supabase is configured
    final isConfigured = SupabaseConfig.supabaseUrl != null &&
        SupabaseConfig.supabaseAnonKey != null &&
        SupabaseConfig.supabaseUrl != 'YOUR_SUPABASE_URL' &&
        SupabaseConfig.supabaseAnonKey != 'YOUR_SUPABASE_ANON_KEY' &&
        SupabaseConfig.supabaseUrl!.isNotEmpty &&
        SupabaseConfig.supabaseAnonKey!.isNotEmpty;

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) {
            final appState = AppState()..initialize();
            return appState;
          },
        ),
        ChangeNotifierProxyProvider<AppState, AttendanceProvider>(
          create: (_) => AttendanceProvider(),
          update: (_, appState, previous) {
            previous ??= AttendanceProvider();
            previous.initialize(appState);
            return previous;
          },
        ),
        ChangeNotifierProxyProvider<AppState, AdminProvider>(
          create: (_) => AdminProvider(),
          update: (_, appState, previous) {
            previous ??= AdminProvider();
            previous.initialize(appState);
            return previous;
          },
        ),
      ],
      child: MaterialApp(
        title: 'Attendance Demo',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
          useMaterial3: true,
        ),
        home: isConfigured ? const AuthWrapper() : const InitScreen(),
      ),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, appState, _) {
        // Show loading during authentication operations
        if (appState.isLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // Not authenticated - show auth screen
        if (!appState.isAuthenticated) {
          return const AuthScreen();
        }

        // Authenticated but no profile - redirect to CompleteProfile
        if (!appState.hasProfile) {
          return const CompleteProfileScreen();
        }

        // Authenticated with profile - route based on role
        if (appState.isAdmin) {
          return const AdminMainScreen();
        } else {
          return const StudentHomeScreen();
        }
      },
    );
  }
}

