# Setup Guide

## Quick Start

### 1. Configure Supabase Credentials

Open `lib/main.dart` and replace:
- `YOUR_SUPABASE_URL` with your Supabase project URL
- `YOUR_SUPABASE_ANON_KEY` with your Supabase anon key

You can find these in your Supabase project:
- Go to Settings → API
- Copy "Project URL" → This is your SUPABASE_URL
- Copy "anon public" key → This is your SUPABASE_ANON_KEY

### 2. Run Database Scripts

Execute these SQL scripts in Supabase SQL Editor (in order):
1. `dbscript/schema.sql` - Creates all tables
2. `dbscript/rls_policies.sql` - Sets up security
3. `dbscript/views_and_functions.sql` - Creates views and functions

### 3. Install Dependencies

```bash
flutter pub get
```

### 4. Configure Permissions

#### Android (android/app/src/main/AndroidManifest.xml)
Add these permissions inside `<manifest>`:
```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
```

#### iOS (ios/Runner/Info.plist)
Add these keys:
```xml
<key>NSCameraUsageDescription</key>
<string>We need camera access to capture selfie for attendance</string>
<key>NSLocationWhenInUseUsageDescription</key>
<string>We need location access to verify your attendance location</string>
```

### 5. Create Storage Bucket

In Supabase Dashboard:
1. Go to Storage
2. Create a new bucket named `attendance-proofs`
3. Make it public (or configure policies as needed)

### 6. Run the App

```bash
flutter run
```

## Testing

1. Sign up as an Admin user
2. Sign up as an Employee user
3. Assign the employee to a site (via Supabase dashboard or SQL)
4. Test clock in/out functionality

## Features Implemented

✅ Email/Password authentication  
✅ Role-based navigation (admin/employee)  
✅ Clock In/Out  
✅ GPS capture + geo-fencing  
✅ Offline clocking with auto-sync  
✅ Selfie capture + face detection  
✅ Fake GPS detection  
✅ Admin dashboard + flagged logs  
✅ State management with Provider  

