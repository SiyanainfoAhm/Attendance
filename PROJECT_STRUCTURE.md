# Project Structure

## Complete Flutter + Supabase Attendance Demo App

### Folder Structure

```
Attendance/
├── dbscript/
│   ├── schema.sql                    # Database schema (tables, indexes, seed data)
│   ├── rls_policies.sql              # Row Level Security policies
│   └── views_and_functions.sql       # Views and dashboard function
│
├── lib/
│   ├── main.dart                     # App entry point with routing
│   │
│   ├── config/
│   │   └── supabase_config.dart       # Supabase initialization
│   │
│   ├── models/
│   │   ├── attendance_log.dart       # Attendance log model
│   │   ├── site.dart                 # Site/location model
│   │   └── user_profile.dart         # User profile model
│   │
│   ├── providers/
│   │   ├── admin_provider.dart       # Admin state management
│   │   ├── attendance_provider.dart  # Attendance state management
│   │   └── auth_provider.dart        # Authentication state management
│   │
│   ├── screens/
│   │   ├── admin_dashboard.dart      # Admin dashboard with stats and flagged logs
│   │   ├── clock_screen.dart         # Clock in/out screen
│   │   ├── employee_dashboard.dart   # Employee dashboard
│   │   ├── init_screen.dart          # Initialization error screen
│   │   └── login_screen.dart         # Login/signup screen
│   │
│   ├── services/
│   │   ├── attendance_service.dart   # Attendance CRUD operations
│   │   ├── auth_service.dart         # Authentication service
│   │   ├── face_detection_service.dart # Face detection (simplified)
│   │   ├── gps_service.dart          # GPS and geofencing service
│   │   └── offline_service.dart      # Offline storage and sync
│   │
│   ├── utils/
│   │   └── constants.dart            # App constants
│   │
│   └── widgets/
│       └── camera_widget.dart        # Camera widget for selfie capture
│
├── pubspec.yaml                      # Flutter dependencies
├── README.md                         # Project overview
├── SETUP.md                          # Detailed setup instructions
└── PROJECT_STRUCTURE.md              # This file
```

## Key Features

### Authentication
- Email/password sign up and sign in
- Role-based access (admin/employee)
- Automatic profile creation

### Employee Features
- Clock In/Out with GPS tracking
- Selfie capture for verification
- Geofencing validation
- Fake GPS detection
- Offline support with auto-sync
- Location status display

### Admin Features
- Dashboard with statistics
- View today's logs
- View flagged logs (mock location, outside geofence, offline)
- Real-time data refresh

### Technical Features
- Provider for state management
- Offline-first with SQLite
- Automatic sync when online
- GPS accuracy tracking
- Face detection (simplified - can be enhanced with ML Kit)
- Storage integration for proof images

## Database Tables (all prefixed with `attendance_`)

1. `attendance_sites` - Location sites with geofencing
2. `attendance_profiles` - User profiles with roles
3. `attendance_logs` - Attendance records
4. `attendance_face_enrollments` - Face enrollment data

## Views

1. `attendance_v_today_logs` - Today's logs with user and site info
2. `attendance_v_flagged_logs` - Flagged logs for review

## Functions

1. `attendance_get_dashboard_stats()` - Returns dashboard statistics as JSON

## Next Steps

1. Set SUPABASE_URL and SUPABASE_ANON_KEY in `lib/main.dart`
2. Run database scripts in Supabase SQL Editor
3. Create storage bucket `attendance-proofs` in Supabase
4. Configure Android/iOS permissions
5. Run `flutter pub get`
6. Run the app!

