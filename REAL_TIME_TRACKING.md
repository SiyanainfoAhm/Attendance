# Real-Time Hours Tracking & Productive Hours Calculation

## ✅ **Implementation Status: COMPLETE**

The app now includes comprehensive real-time hours tracking with periodic data storage for productive hours calculation.

---

## 📋 **Features Implemented**

### 1. **Real-Time Hours Tracking**
- ✅ Tracks hours worked in real-time when clocked in
- ✅ Updates every second for UI display
- ✅ Automatically starts when user clocks in
- ✅ Automatically stops when user clocks out
- ✅ Displays formatted hours (e.g., "8h 30m")

### 2. **Periodic Data Storage (Every 5 Minutes)**
- ✅ Stores location and time data every 5 minutes
- ✅ Works both online and offline
- ✅ Online: Stores directly to `attendance_tracking` table
- ✅ Offline: Stores to Hive for later sync
- ✅ Includes hours worked, location, and timestamp

### 3. **Productive Hours Calculation**
- ✅ Calculates total hours from clock in to clock out
- ✅ Uses tracking data for accurate calculation
- ✅ Falls back to simple time difference if tracking data unavailable

### 4. **UI Display**
- ✅ Real-time hours display on employee home screen
- ✅ Shows formatted hours (e.g., "8h 30m")
- ✅ Shows clock in time
- ✅ Updates every second while tracking

---

## 🏗️ **Architecture**

### **Components:**

1. **HoursTrackerService** (`lib/services/hours_tracker_service.dart`)
   - Singleton service for tracking hours
   - Manages timers for real-time updates and periodic storage
   - Handles online/offline storage logic

2. **AttendanceProvider** (`lib/providers/attendance_provider.dart`)
   - Integrates hours tracker with attendance flow
   - Starts tracking on clock in
   - Stops tracking on clock out
   - Provides getters for UI consumption

3. **Database Table** (`dbscript/add_tracking_table.sql`)
   - `attendance_tracking` table for periodic updates
   - Stores: user_id, clock_in_time, tracking_time, hours_worked_seconds, location
   - Includes RLS policies for security

4. **UI Components**
   - Real-time hours display card on employee home screen
   - Updates automatically every second

---

## 🔄 **How It Works**

### **Clock In Flow:**
```
User clicks "Clock In"
  ↓
AttendanceService.punch() creates clock in record
  ↓
If successful:
  → HoursTrackerService.startTracking(userId, clockInTime)
  → Starts real-time timer (updates every 1 second)
  → Starts periodic storage timer (stores every 5 minutes)
  → Stores initial tracking point
  ↓
UI displays real-time hours (updates every second)
```

### **During Work Hours:**
```
Every 5 Minutes:
  ↓
Get current location
  ↓
Calculate hours worked (now - clockInTime)
  ↓
Check connectivity:
  ├─ Online → Store to attendance_tracking table
  └─ Offline → Store to Hive (syncs later)
  ↓
Continue tracking...
```

### **Clock Out Flow:**
```
User clicks "Clock Out"
  ↓
AttendanceService.punch() creates clock out record
  ↓
If successful:
  → HoursTrackerService.stopTracking()
  → Stops all timers
  → Calculates final productive hours
  ↓
Hours tracking stops, UI updates
```

### **Productive Hours Calculation:**
```
When clocking out:
  ↓
Get all tracking points between clock in and clock out
  ↓
Use last tracking point's hours_worked_seconds
  ↓
OR fallback to: clockOutTime - clockInTime
  ↓
Store/display total productive hours
```

---

## 📊 **Data Storage**

### **Online Storage:**
- **Table**: `attendance_tracking`
- **Fields**:
  - `user_id`: User identifier
  - `clock_in_time_utc`: When user clocked in
  - `tracking_time_utc`: When this tracking point was recorded
  - `hours_worked_seconds`: Total seconds worked at this point
  - `lat`, `lng`, `accuracy_m`: Location data
  - `is_offline`: Whether stored offline initially

### **Offline Storage:**
- **Storage**: Hive (local NoSQL database)
- **Format**: Special "TRACKING" punch type
- **Data**: Includes clock in time and hours worked in remarks
- **Sync**: Automatically syncs when device comes online

---

## 🎯 **Usage**

### **For Employees:**
1. Clock in → Hours tracking starts automatically
2. See real-time hours on home screen (updates every second)
3. Work normally → Location/time stored every 5 minutes
4. Clock out → Hours tracking stops, final hours calculated

### **For Admins:**
- Can view all tracking data via `attendance_tracking` table
- Can calculate productive hours for any user
- Can see location history during work hours

---

## 🔧 **Setup Instructions**

### **1. Run Database Migration:**
```sql
-- Run this in Supabase SQL Editor
-- File: dbscript/add_tracking_table.sql
```

### **2. The Code is Already Integrated:**
- ✅ HoursTrackerService created
- ✅ AttendanceProvider updated
- ✅ UI components added
- ✅ Automatic start/stop on clock in/out

### **3. No Additional Configuration Needed:**
- Works automatically when users clock in/out
- Handles online/offline scenarios
- Syncs automatically when online

---

## 📝 **Key Methods**

### **HoursTrackerService:**
- `startTracking(userId, clockInTime)` - Start tracking
- `stopTracking()` - Stop tracking
- `getCurrentHoursWorked()` - Get current duration
- `getFormattedHoursWorked()` - Get formatted string
- `calculateProductiveHours(clockIn, clockOut)` - Calculate total hours

### **AttendanceProvider:**
- `isTracking` - Whether currently tracking
- `currentHoursWorked` - Current duration
- `formattedHoursWorked` - Formatted string
- `clockInTime` - When clocked in

---

## ⚠️ **Important Notes**

1. **Database Table Required:**
   - Must run `add_tracking_table.sql` in Supabase
   - If table doesn't exist, falls back to offline storage

2. **Battery Considerations:**
   - Periodic location updates every 5 minutes
   - Real-time UI updates every 1 second
   - Optimized to minimize battery impact

3. **Offline Support:**
   - All tracking data stored locally when offline
   - Automatically syncs when device comes online
   - No data loss during offline periods

4. **Privacy:**
   - Location data only stored every 5 minutes
   - Users can see their own tracking data
   - Admins can view all tracking data (with proper RLS)

---

## 🚀 **Future Enhancements (Optional)**

- [ ] Background tracking (even when app is closed)
- [ ] Break time detection and deduction
- [ ] Productivity analytics dashboard
- [ ] Export tracking data to reports
- [ ] Geofence-based productive hours (only count hours inside geofence)

---

## ✅ **Summary**

The app now provides:
- ✅ **Real-time hours tracking** when clocked in
- ✅ **Periodic data storage** every 5 minutes (online & offline)
- ✅ **Productive hours calculation** from IN to OUT
- ✅ **Live UI updates** showing current hours worked
- ✅ **Automatic start/stop** on clock in/out
- ✅ **Offline support** with automatic sync

**Everything works automatically - no user action required!**

