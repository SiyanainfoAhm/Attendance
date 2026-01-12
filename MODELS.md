# Dart Models Documentation

## Overview

Complete Dart models mapped to `attendance_` database tables with proper null safety, JSON serialization, and field mapping.

## Models

### 1. `attendance_profile.dart` → `attendance_profiles` table

**File:** `lib/models/attendance_profile.dart`

**Fields:**
- `userId` (String) - Primary key, maps to `user_id`
- `name` (String) - Maps to `name`
- `role` (String) - Maps to `role` ('admin' or 'employee')
- `assignedSiteId` (String?) - Maps to `assigned_site_id` (nullable)
- `createdAt` (DateTime) - Maps to `created_at`
- `updatedAt` (DateTime) - Maps to `updated_at`

**Methods:**
- `fromJson()` - Creates from database JSON
- `toJson()` - Converts to database JSON
- `copyWith()` - Creates copy with updated fields
- `isAdmin` / `isEmployee` - Helper getters

---

### 2. `attendance_site.dart` → `attendance_sites` table

**File:** `lib/models/attendance_site.dart`

**Fields:**
- `id` (String) - Primary key UUID, maps to `id`
- `name` (String) - Maps to `name` (unique)
- `lat` (double) - Maps to `lat`
- `lng` (double) - Maps to `lng`
- `radiusM` (int) - Maps to `radius_m`
- `isActive` (bool) - Maps to `is_active` (default: true)
- `createdAt` (DateTime) - Maps to `created_at`

**Methods:**
- `fromJson()` - Creates from database JSON
- `toJson()` - Converts to database JSON
- `copyWith()` - Creates copy with updated fields

---

### 3. `attendance_log.dart` → `attendance_logs` table

**File:** `lib/models/attendance_log.dart`

**Fields:**
- `id` (String?) - Primary key UUID, maps to `id` (nullable for new records)
- `userId` (String) - Maps to `user_id`
- `punchType` (String) - Maps to `punch_type` ('IN' or 'OUT')
- `timeUtc` (DateTime) - Maps to `time_utc`
- `lat` (double?) - Maps to `lat` (nullable)
- `lng` (double?) - Maps to `lng` (nullable)
- `accuracyM` (double?) - Maps to `accuracy_m` (nullable)
- `geoStatus` (String?) - Maps to `geo_status` ('inside' or 'outside', nullable)
- `faceStatus` (String?) - Maps to `face_status` ('passed', 'failed', 'skipped', nullable)
- `isOffline` (bool) - Maps to `is_offline` (default: false)
- `isMockLocation` (bool) - Maps to `is_mock_location` (default: false)
- `proofUrl` (String?) - Maps to `proof_url` (nullable)
- `deviceId` (String?) - Maps to `device_id` (nullable)
- `remarks` (String?) - Maps to `remarks` (nullable)
- `createdAt` (DateTime?) - Maps to `created_at` (nullable)

**Methods:**
- `fromJson()` - Creates from database JSON
- `toJson()` - Converts to database JSON (omits null values)
- `copyWith()` - Creates copy with updated fields
- `isClockIn` / `isClockOut` - Helper getters
- `isInsideGeofence` / `isFaceVerified` - Helper getters

---

### 4. `offline_punch.dart` → `pending_logs` (local SQLite table)

**File:** `lib/models/offline_punch.dart`

**Fields:**
- `id` (String) - Primary key, local ID
- `userId` (String) - Maps to `user_id`
- `punchType` (String) - Maps to `punch_type`
- `timeUtc` (DateTime) - Maps to `time_utc`
- `lat` (double?) - Maps to `lat` (nullable)
- `lng` (double?) - Maps to `lng` (nullable)
- `accuracyM` (double?) - Maps to `accuracy_m` (nullable)
- `geoStatus` (String?) - Maps to `geo_status` (nullable)
- `faceStatus` (String?) - Maps to `face_status` (nullable)
- `isOffline` (bool) - Maps to `is_offline` (always true, default: true)
- `isMockLocation` (bool) - Maps to `is_mock_location` (default: false)
- `proofUrl` (String?) - Maps to `proof_url` (nullable)
- `deviceId` (String?) - Maps to `device_id` (nullable)
- `remarks` (String?) - Maps to `remarks` (nullable)
- `createdAt` (DateTime?) - Maps to `created_at` (nullable)
- `synced` (bool) - Maps to `synced` (default: false) - **Local only field**

**Methods:**
- `fromJson()` - Creates from SQLite JSON (handles INTEGER booleans)
- `toJson()` - Converts to SQLite JSON (converts bool to INTEGER 0/1)
- `toAttendanceLog()` - Converts to AttendanceLog for server sync
- `fromAttendanceLog()` - Creates from AttendanceLog
- `copyWith()` - Creates copy with updated fields
- `markAsSynced()` - Helper to mark as synced
- `isClockIn` / `isClockOut` - Helper getters
- `isInsideGeofence` / `isFaceVerified` - Helper getters

## Key Features

✅ **Null Safety** - All models use proper null safety with `?` for nullable fields  
✅ **Field Mapping** - Exact mapping to database column names (snake_case)  
✅ **JSON Serialization** - Complete `fromJson()` and `toJson()` methods  
✅ **Type Conversion** - Handles num to double, int to bool conversions  
✅ **Helper Methods** - `copyWith()`, equality operators, toString()  
✅ **Documentation** - Inline comments explaining each field  

## Usage Examples

### Creating from Database Response
```dart
final json = await supabase.from('attendance_profiles').select().single();
final profile = AttendanceProfile.fromJson(json);
```

### Converting to Database Format
```dart
final profile = AttendanceProfile(...);
final json = profile.toJson();
await supabase.from('attendance_profiles').insert(json);
```

### Offline Queue to Server Sync
```dart
final offlinePunch = OfflinePunch.fromJson(sqliteRow);
final attendanceLog = offlinePunch.toAttendanceLog();
await supabase.from('attendance_logs').insert(attendanceLog.toJson());
```

## Updated Files

All service and provider files have been updated to use the new model names:
- `lib/services/auth_service.dart` → Uses `AttendanceProfile`
- `lib/services/attendance_service.dart` → Uses `AttendanceSite`
- `lib/providers/auth_provider.dart` → Uses `AttendanceProfile`
- `lib/providers/attendance_provider.dart` → Uses `AttendanceSite`

