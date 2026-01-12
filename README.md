# Attendance Demo App

Flutter + Supabase attendance tracking application with GPS geofencing, face detection, and offline support.

## Setup Instructions

### 1. Supabase Setup

1. Run the SQL scripts in `dbscript/` folder in Supabase SQL Editor:
   - `schema.sql` - Creates all tables
   - `rls_policies.sql` - Sets up Row Level Security
   - `views_and_functions.sql` - Creates views and functions

2. Get your Supabase credentials:
   - Go to your Supabase project settings
   - Copy your Project URL (SUPABASE_URL)
   - Copy your anon/public key (SUPABASE_ANON_KEY)

### 2. Flutter Setup

1. Update `lib/config/supabase_config.dart` or `lib/main.dart` with your Supabase credentials:

```dart
// In lib/main.dart, uncomment and set:
SupabaseConfig.supabaseUrl = 'YOUR_SUPABASE_URL';
SupabaseConfig.supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY';
await SupabaseConfig.initialize();
```

2. Install dependencies:
```bash
flutter pub get
```

3. Run the app:
```bash
flutter run
```

## Features

- ✅ Email/Password authentication
- ✅ Role-based navigation (Admin/Employee)
- ✅ Clock In/Out with GPS tracking
- ✅ Geofencing validation
- ✅ Selfie capture with face detection
- ✅ Fake GPS detection
- ✅ Offline support with auto-sync
- ✅ Admin dashboard with flagged logs
- ✅ Real-time statistics

## Permissions Required

- Camera (for selfie capture)
- Location (for GPS tracking)

## Database Tables

All tables use `attendance_` prefix:
- `attendance_sites` - Location sites
- `attendance_profiles` - User profiles
- `attendance_logs` - Attendance records
- `attendance_face_enrollments` - Face enrollment data

## State Management

Uses Provider for state management throughout the app.

