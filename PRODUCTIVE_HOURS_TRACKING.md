# Productive Hours & Zone Tracking

## ✅ **Implementation Status: COMPLETE**

The app now tracks **productive hours** (time inside geofence/zone) separately from **total hours worked**, for both online and offline scenarios.

---

## 📋 **Features Implemented**

### 1. **Geofence Status Tracking**
- ✅ Checks geofence status every 5 minutes during work hours
- ✅ Stores `geo_status`: `'inside'` or `'outside'` with each tracking point
- ✅ Works for both online and offline scenarios
- ✅ Location data stored with each tracking point

### 2. **Productive Hours Calculation**
- ✅ Tracks time spent **inside geofence** (productive/zone time)
- ✅ Tracks time spent **outside geofence** (non-productive time)
- ✅ Calculates productive hours in real-time
- ✅ Stores productive hours with each tracking update
- ✅ Calculates final productive hours from stored tracking data

### 3. **Online & Offline Support**
- ✅ **Online**: Stores to `attendance_tracking` table with geo_status
- ✅ **Offline**: Stores to Hive with geo_status in remarks
- ✅ Syncs offline tracking data when device comes online
- ✅ Preserves productive hours calculation across online/offline transitions

### 4. **UI Display**
- ✅ Shows **Total Hours** (all time worked)
- ✅ Shows **In Zone** hours (productive time inside geofence)
- ✅ Updates in real-time
- ✅ Displays clock in time

---

## 🏗️ **Database Schema**

### **attendance_tracking Table:**
```sql
- user_id: User identifier
- clock_in_time_utc: When user clocked in
- tracking_time_utc: When this tracking point was recorded
- hours_worked_seconds: Total seconds worked at this point
- productive_hours_seconds: Total seconds spent inside geofence
- lat, lng, accuracy_m: Location data
- geo_status: 'inside' or 'outside' (geofence status)
- is_offline: Whether stored offline initially
```

---

## 🔄 **How It Works**

### **Periodic Tracking (Every 5 Minutes):**

```
Every 5 Minutes:
  ↓
Get current location
  ↓
Check geofence status (inside/outside)
  ↓
Calculate time since last tracking point
  ↓
If inside geofence:
  → Add time to productive hours
If outside geofence:
  → Don't add to productive hours
  ↓
Store tracking data:
  - Total hours worked
  - Productive hours (cumulative)
  - Geofence status
  - Location coordinates
  ↓
Online → Store to database
Offline → Store to Hive (syncs later)
```

### **Productive Hours Calculation:**

1. **Real-Time (During Work):**
   - Accumulates time spent inside geofence
   - Updates every 5 minutes when tracking point is stored
   - Shows live productive hours on UI

2. **Final Calculation (After Clock Out):**
   - Queries all tracking points between clock in and clock out
   - Sums time periods where `geo_status = 'inside'`
   - Returns total productive hours

---

## 📊 **Data Flow**

### **Online Scenario:**
```
Clock In
  ↓
Every 5 minutes:
  → Get location
  → Check geofence
  → Calculate productive time
  → Store to attendance_tracking table
  ↓
Clock Out
  → Calculate final productive hours from database
```

### **Offline Scenario:**
```
Clock In
  ↓
Every 5 minutes:
  → Get location
  → Check geofence
  → Calculate productive time
  → Store to Hive (offline)
  ↓
Device comes online
  → Sync offline tracking data
  → Upload to attendance_tracking table
  ↓
Clock Out
  → Calculate final productive hours from database
```

---

## 🎯 **Usage**

### **For Employees:**
- See **Total Hours** (all time from clock in)
- See **In Zone** hours (time inside geofence)
- Both update in real-time
- Productive hours only count time inside the work zone

### **For Admins:**
- View productive vs non-productive time for each employee
- Analyze time spent inside vs outside geofence
- Generate reports on productive hours
- Track location history during work hours

---

## 📝 **Key Methods**

### **HoursTrackerService:**
- `getProductiveHours()` - Get current productive hours (Duration)
- `getFormattedProductiveHours()` - Get formatted string (e.g., "7h 30m")
- `calculateProductiveHoursFromTracking()` - Calculate from database
- `calculateTotalHoursFromTracking()` - Calculate total hours from database

### **AttendanceProvider:**
- `productiveHours` - Current productive hours (Duration)
- `formattedProductiveHours` - Formatted string
- `currentHoursWorked` - Total hours worked
- `formattedHoursWorked` - Formatted total hours

---

## 🔧 **Setup Instructions**

### **1. Run Database Migration:**
```sql
-- Run this in Supabase SQL Editor
-- File: dbscript/add_tracking_table.sql
-- This creates the attendance_tracking table with geo_status and productive_hours_seconds
```

### **2. The Code is Already Integrated:**
- ✅ HoursTrackerService tracks geofence status
- ✅ Stores productive hours with each update
- ✅ UI displays both total and productive hours
- ✅ Works automatically for online and offline

---

## 📈 **Example Scenarios**

### **Scenario 1: Employee Works Entire Day Inside Zone**
- Clock In: 9:00 AM
- Clock Out: 5:00 PM
- **Total Hours**: 8h 0m
- **Productive Hours**: 8h 0m (100% productive)

### **Scenario 2: Employee Leaves Zone for Lunch**
- Clock In: 9:00 AM
- Leaves zone: 12:00 PM (for lunch)
- Returns to zone: 1:00 PM
- Clock Out: 5:00 PM
- **Total Hours**: 8h 0m
- **Productive Hours**: 7h 0m (87.5% productive)

### **Scenario 3: Employee Works Partially Offline**
- Clock In: 9:00 AM (online)
- Goes offline: 10:00 AM
- Works offline: 10:00 AM - 2:00 PM
- Comes online: 2:00 PM
- Clock Out: 5:00 PM
- **Total Hours**: 8h 0m
- **Productive Hours**: Calculated from all tracking points (online + synced offline)

---

## ⚠️ **Important Notes**

1. **Geofence Required:**
   - Productive hours only tracked if user has assigned site
   - If no site assigned, all time is considered productive

2. **Tracking Frequency:**
   - Location checked every 5 minutes
   - More frequent checks would drain battery faster
   - 5-minute intervals provide good balance

3. **Accuracy:**
   - Productive hours calculated from 5-minute tracking points
   - If status changes between points, time is split proportionally
   - More accurate than simple IN/OUT calculation

4. **Offline Support:**
   - All tracking data stored locally when offline
   - Geofence status preserved in offline storage
   - Automatically syncs when device comes online
   - No data loss during offline periods

---

## ✅ **Summary**

The app now provides:
- ✅ **Total Hours Tracking** - All time from clock in to clock out
- ✅ **Productive Hours Tracking** - Time spent inside geofence/zone
- ✅ **Geofence Status** - Tracks inside/outside status every 5 minutes
- ✅ **Online & Offline Support** - Works in both scenarios
- ✅ **Real-Time Display** - Shows both metrics live
- ✅ **Accurate Calculation** - Based on periodic tracking data

**Everything works automatically - tracks productive hours based on geofence status!**

