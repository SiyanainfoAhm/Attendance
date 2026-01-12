# Attendance System - Complete Workflow & Data Flow

## Overview
This document explains the complete workflow, data flow, user roles, and how attendance data is stored in the system.

---

## 1. USER ROLES

### Two Roles:
- **Admin** (`role = 'admin'`): Can view all attendance logs, manage sites, view all employee data
- **Employee** (`role = 'employee'`): Can clock in/out, view own attendance history

### Role Storage:
- Stored in: `attendance_profiles` table
- Field: `role` (CHECK constraint: 'admin' or 'employee')
- Determines dashboard access and permissions

---

## 2. POST-LOGIN DATA FLOW

### Step-by-Step After Login:

```
1. User enters email/password → AuthScreen
   ↓
2. appState.signIn() called
   ↓
3. AuthService authenticates with Supabase Auth
   ↓
4. AppState automatically loads:
   - User profile from attendance_profiles table
   - Assigned site from attendance_sites table (if profile has assigned_site_id)
   ↓
5. Navigation based on state:
   - No profile → CompleteProfileScreen
   - Has profile + admin → AdminDashboard
   - Has profile + employee → EmployeeDashboard
```

### Data Loaded on Login:
- **User Profile** (`attendance_profiles`): name, role, assigned_site_id
- **Assigned Site** (`attendance_sites`): site name, lat/lng, radius_m (for geofencing)
- **Session**: Supabase auth session token

---

## 3. ATTENDANCE CLOCK IN/OUT WORKFLOW

### Complete Flow When User Clicks "Clock In" or "Clock Out":

```
Step 1: Load Profile & Site
  → Get user profile from attendance_profiles
  → Get assigned site from attendance_sites (if assigned)
  
Step 2: Capture Selfie (Image)
  → SelfieService captures photo using camera
  → Image saved LOCALLY first: /app_documents/selfies/selfie_[timestamp].jpg
  → This is a temporary local file path
  
Step 3: Face Detection
  → FaceService uses Google ML Kit to detect face in selfie
  → Checks if at least 1 face is present
  → Result: face_status = 'passed' or 'failed'
  
Step 4: Get GPS Location
  → LocationService gets current GPS coordinates
  → Checks if location is mocked (fake GPS detection)
  → Calculates distance from assigned site center
  → Determines geo_status: 'inside' or 'outside' geofence
  
Step 5: Check Connectivity
  → Checks if device is online or offline
  
Step 6A: IF ONLINE → Upload & Save
  → Upload selfie image to Supabase Storage:
     - Bucket: 'attendance-proofs'
     - Path: {user_id}/{timestamp}.jpg
     - Returns: proof_url (public URL)
  → Insert record into attendance_logs table with:
     - proof_url (URL to uploaded image)
     - All other attendance data
     
Step 6B: IF OFFLINE → Save Locally
  → Save selfie path locally (keep file on device)
  → Save attendance data to local SQLite database
  → Mark as is_offline = true
  → When online later, SyncService uploads image and syncs data
```

---

## 4. IMAGE STORAGE WORKFLOW

### Image Storage Process:

**BEFORE Clock In/Out:**
1. Selfie is captured → Saved to **local device storage** first
   - Path: `/app_documents/selfies/selfie_[timestamp].jpg`
   - This is temporary local storage

**DURING Clock In/Out (Online):**
2. Image is uploaded to **Supabase Storage**:
   - Bucket: `attendance-proofs`
   - Folder structure: `{user_id}/{timestamp}.jpg`
   - Example: `550e8400-e29b-41d4-a716-446655440000/1234567890.jpg`
3. Upload returns a **public URL** (proof_url)
4. This URL is stored in `attendance_logs.proof_url` field

**DURING Clock In/Out (Offline):**
2. Image stays on **local device** (not uploaded yet)
3. Local file path stored in offline SQLite database
4. When device comes online, SyncService:
   - Uploads image to Supabase Storage
   - Gets proof_url
   - Updates attendance_logs record with proof_url

**Summary:**
- **Local storage**: Temporary, used during capture
- **Supabase Storage**: Permanent, stores proof images
- **Database**: Stores URL reference (proof_url), not the image itself

---

## 5. DATABASE TABLES & DATA STORAGE

### Table 1: `attendance_profiles`
**Purpose**: User profile information

**Columns:**
- `user_id` (UUID, PK) → References `auth.users(id)`
- `name` (TEXT) → User's display name
- `role` (TEXT) → 'admin' or 'employee'
- `assigned_site_id` (UUID, FK) → References `attendance_sites(id)`
- `created_at` (TIMESTAMPTZ)
- `updated_at` (TIMESTAMPTZ)

**When Created:**
- After user signs up, on CompleteProfileScreen
- One record per user

---

### Table 2: `attendance_sites`
**Purpose**: Geofence locations (work sites)

**Columns:**
- `id` (UUID, PK)
- `name` (TEXT, UNIQUE) → e.g., "University Campus"
- `lat` (DOUBLE PRECISION) → Latitude of site center
- `lng` (DOUBLE PRECISION) → Longitude of site center
- `radius_m` (INTEGER) → Geofence radius in meters (default: 200m)
- `is_active` (BOOLEAN) → Whether site is active
- `created_at` (TIMESTAMPTZ)

**When Created:**
- Manually by admin or via seed data
- Example: "University Campus" at lat: 22.5726, lng: 88.3639, radius: 200m

---

### Table 3: `attendance_logs`
**Purpose**: All clock in/out records

**Columns:**
- `id` (UUID, PK) → Auto-generated
- `user_id` (UUID, FK) → References `auth.users(id)`
- `punch_type` (TEXT) → 'IN' or 'OUT'
- `time_utc` (TIMESTAMPTZ) → UTC timestamp of punch
- `lat` (DOUBLE PRECISION) → GPS latitude when punched
- `lng` (DOUBLE PRECISION) → GPS longitude when punched
- `accuracy_m` (DOUBLE PRECISION) → GPS accuracy in meters
- `geo_status` (TEXT) → 'inside' or 'outside' geofence
- `face_status` (TEXT) → 'passed', 'failed', or 'skipped'
- `is_offline` (BOOLEAN) → Whether originally saved offline
- `is_mock_location` (BOOLEAN) → Whether fake GPS detected
- `proof_url` (TEXT) → URL to selfie image in Supabase Storage
- `device_id` (TEXT) → Device identifier
- `remarks` (TEXT) → Optional user remarks
- `created_at` (TIMESTAMPTZ) → Record creation time

**When Created:**
- Every time user clocks in or out
- One record per punch

**Example Record:**
```json
{
  "id": "abc-123",
  "user_id": "user-456",
  "punch_type": "IN",
  "time_utc": "2024-01-15T10:30:00Z",
  "lat": 23.026325,
  "lng": 72.528387,
  "accuracy_m": 5.0,
  "geo_status": "outside",
  "face_status": "passed",
  "is_offline": false,
  "is_mock_location": false,
  "proof_url": "https://[project].supabase.co/storage/v1/object/public/attendance-proofs/user-456/1234567890.jpg",
  "device_id": "android-device-123",
  "remarks": null,
  "created_at": "2024-01-15T10:30:05Z"
}
```

---

### Table 4: `attendance_face_enrollments`
**Purpose**: Face enrollment photos (for future face recognition)

**Columns:**
- `id` (UUID, PK)
- `user_id` (UUID, FK) → References `auth.users(id)`
- `enrolled_photo_url` (TEXT) → URL to enrolled face photo
- `created_at` (TIMESTAMPTZ)

**When Created:**
- When user enrolls face (currently not used in clock in/out, but stored for future use)

---

## 6. STORAGE BUCKET: `attendance-proofs`

**Purpose**: Stores selfie proof images

**Structure:**
```
attendance-proofs/
  ├── {user_id_1}/
  │   ├── 1234567890.jpg
  │   ├── 1234567891.jpg
  │   └── ...
  ├── {user_id_2}/
  │   ├── 1234567892.jpg
  │   └── ...
  └── ...
```

**Access:**
- Users can upload to their own folder: `/{user_id}/*`
- Users can read their own files
- Admins can read all files
- Files are private (not public bucket, uses RLS policies)

**URL Format:**
```
https://[project-id].supabase.co/storage/v1/object/public/attendance-proofs/{user_id}/{filename}
```

---

## 7. OFFLINE SUPPORT

### Offline Storage:
- **Local SQLite Database**: Stores attendance logs when offline
- **Local File System**: Keeps selfie images on device

### Sync Process:
1. When device comes online, `SyncService` runs
2. For each offline log:
   - Upload selfie image to Supabase Storage
   - Get proof_url
   - Insert record into `attendance_logs` table
   - Mark as synced in local database
3. Sync happens automatically on app start or manually via sync button

---

## 8. SECURITY & PERMISSIONS (RLS Policies)

### Row Level Security (RLS):
- **attendance_profiles**: Users can only read/update their own profile; Admins can read all
- **attendance_logs**: Users can only read their own logs; Admins can read all
- **attendance_sites**: All authenticated users can read sites
- **Storage**: Users can upload/read only their own folder; Admins can read all

---

## 9. COMPLETE ATTENDANCE FLOW SUMMARY

```
LOGIN
  ↓
Load Profile & Site
  ↓
Navigate to Dashboard (Admin/Employee)
  ↓
[Employee clicks Clock In/Out]
  ↓
1. Capture Selfie → Save locally
2. Detect Face → Check if face present
3. Get GPS → Check location & geofence
4. Check Connectivity
  ↓
IF ONLINE:
  → Upload selfie to Supabase Storage
  → Get proof_url
  → Insert record to attendance_logs (with proof_url)
  
IF OFFLINE:
  → Save selfie locally
  → Save to local SQLite
  → Mark is_offline = true
  → Later: SyncService uploads & syncs
```

---

## 10. KEY POINTS

✅ **Images are stored AFTER capture, BEFORE database insert**
- Local storage first (temporary)
- Supabase Storage second (permanent)
- Database stores URL reference only

✅ **User roles determine access**
- Admin: Full access to all data
- Employee: Own data only

✅ **Offline support**
- Works without internet
- Syncs when online

✅ **Data stored in 4 main tables**
- `attendance_profiles`: User info & role
- `attendance_sites`: Geofence locations
- `attendance_logs`: All punch records
- `attendance_face_enrollments`: Face enrollment (future use)

✅ **Storage bucket stores images**
- One folder per user
- Private access with RLS
- URLs stored in database


