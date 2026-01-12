# App Check Frequencies & Status

## 📊 **Complete Status of All Periodic Checks**

This document details how often the app checks for location, connectivity, and other status updates.

---

## 🔄 **Location Updates**

### **1. Location Check Frequency: Every 1 Minute**
- **Where**: Employee Home Screen, Employee Dashboard, Clock Screen
- **What it does**: 
  - Gets current GPS position
  - Checks geofence status (inside/outside)
  - Updates location display
  - Detects mock/fake GPS
- **Timeout**: 15 seconds per location request
- **Files**: 
  - `lib/screens/employee_home_screen.dart` (line 37-38)
  - `lib/screens/employee_dashboard.dart` (line 35-36)
  - `lib/screens/clock_screen.dart` (line 36-37)

```dart
_locationUpdateTimer = Timer.periodic(
  const Duration(minutes: 1),  // Every 1 minute
  (timer) {
    attendanceProvider.updateLocation();
  },
);
```

**Status**: ✅ **ACTIVE** - Updates location every minute when on these screens

---

## 📡 **Connectivity Status**

### **2. Connectivity Check: Real-Time (Event-Based)**
- **How**: Uses `connectivity_plus` package with stream listener
- **What it does**:
  - Listens to connectivity changes in real-time
  - Automatically syncs offline logs when device comes online
  - Checks connectivity before sync operations
- **Initial Check**: On app startup
- **Event-Based**: Triggers immediately when connectivity changes
- **Files**: 
  - `lib/services/sync_service.dart` (line 34-36)

```dart
_connectivitySubscription = _connectivity.onConnectivityChanged.listen(
  _onConnectivityChanged,  // Triggers immediately on change
);
```

**Status**: ✅ **ACTIVE** - Monitors connectivity changes in real-time (not periodic, but event-driven)

---

## ⏱️ **Hours Tracking**

### **3. Hours Display Update: Every 1 Second**
- **When**: Only when clocked in
- **What it does**: 
  - Updates UI to show real-time hours worked
  - Calculates time difference from clock in
  - Updates productive hours display
- **Files**: 
  - `lib/providers/attendance_provider.dart` (line 228-230)
  - `lib/services/hours_tracker_service.dart` (line 50)

```dart
_hoursUpdateTimer = Timer.periodic(
  const Duration(seconds: 1),  // Every 1 second
  (_) => notifyListeners(),
);
```

**Status**: ✅ **ACTIVE** - Updates every second when clocked in (for smooth UI)

---

## 💾 **Periodic Data Storage**

### **4. Tracking Data Storage: Every 5 Minutes**
- **When**: Only when clocked in
- **What it does**:
  - Gets current location
  - Checks geofence status
  - Calculates productive hours
  - Stores tracking data to database (online) or Hive (offline)
  - Stores: hours worked, productive hours, location, geofence status
- **Timeout**: 10 seconds for location request
- **Files**: 
  - `lib/services/hours_tracker_service.dart` (line 56-58)

```dart
_periodicStorageTimer = Timer.periodic(
  const Duration(minutes: 5),  // Every 5 minutes
  (_) => _storePeriodicUpdate(),
);
```

**Status**: ✅ **ACTIVE** - Stores tracking data every 5 minutes when clocked in

---

## 📋 **Summary Table**

| Check Type | Frequency | When Active | Purpose |
|------------|-----------|-------------|---------|
| **Location Update** | Every **1 minute** | On employee screens | Update GPS, check geofence |
| **Connectivity** | **Real-time** (event-based) | Always | Monitor network status, auto-sync |
| **Hours Display** | Every **1 second** | When clocked in | Update UI with real-time hours |
| **Tracking Storage** | Every **5 minutes** | When clocked in | Store location, hours, geofence data |

---

## 🎯 **Detailed Breakdown**

### **Location Checks:**
- ✅ **Frequency**: 1 minute intervals
- ✅ **Screens**: Employee Home, Employee Dashboard, Clock Screen
- ✅ **Timeout**: 15 seconds per request
- ✅ **What's checked**: GPS position, geofence status, mock location
- ✅ **Battery Impact**: Moderate (GPS every minute)

### **Connectivity Checks:**
- ✅ **Frequency**: Real-time (event-driven, not periodic)
- ✅ **When**: Immediately on connectivity change
- ✅ **What's checked**: Network status (WiFi, Mobile, None)
- ✅ **Action**: Auto-syncs offline logs when online
- ✅ **Battery Impact**: Low (event listener, not polling)

### **Hours Tracking:**
- ✅ **Frequency**: 1 second intervals (UI only)
- ✅ **When**: Only when clocked in
- ✅ **What's updated**: Hours worked display, productive hours
- ✅ **Battery Impact**: Very low (just UI updates, no GPS)

### **Data Storage:**
- ✅ **Frequency**: 5 minute intervals
- ✅ **When**: Only when clocked in
- ✅ **What's stored**: Location, hours, productive hours, geofence status
- ✅ **Storage**: Database (online) or Hive (offline)
- ✅ **Battery Impact**: Moderate (GPS + network every 5 min)

---

## 🔋 **Battery Impact Analysis**

### **High Impact:**
- ❌ None (all checks are optimized)

### **Moderate Impact:**
- ⚠️ **Location Updates** (1 min): GPS every minute uses battery, but necessary for accuracy
- ⚠️ **Tracking Storage** (5 min): GPS + network every 5 minutes

### **Low Impact:**
- ✅ **Connectivity** (event-based): No polling, just listens to system events
- ✅ **Hours Display** (1 sec): Just UI updates, no hardware access

---

## ⚙️ **Optimization Notes**

1. **Location Updates (1 min)**:
   - Could be increased to 2-3 minutes to save battery
   - But 1 minute provides better geofence accuracy
   - Current setting is a good balance

2. **Tracking Storage (5 min)**:
   - 5 minutes is optimal for:
     - Accurate productive hours calculation
     - Reasonable battery usage
     - Good data granularity
   - Could be increased to 10 minutes, but would reduce accuracy

3. **Hours Display (1 sec)**:
   - Only updates UI, no hardware access
   - Very low battery impact
   - Provides smooth user experience

4. **Connectivity (Real-time)**:
   - Event-driven, not polling
   - Zero battery impact from polling
   - Immediate response to network changes

---

## 📱 **Screen-Specific Behavior**

### **Employee Home Screen:**
- ✅ Location update: Every 1 minute
- ✅ Hours display: Every 1 second (if clocked in)
- ✅ Connectivity: Real-time monitoring

### **Employee Dashboard:**
- ✅ Location update: Every 1 minute
- ✅ Hours display: Every 1 second (if clocked in)
- ✅ Connectivity: Real-time monitoring

### **Clock Screen:**
- ✅ Location update: Every 1 minute
- ✅ Hours display: Every 1 second (if clocked in)
- ✅ Connectivity: Real-time monitoring

### **Other Screens:**
- ❌ No automatic location updates
- ❌ No hours tracking
- ✅ Connectivity: Still monitored (global)

---

## 🔄 **Background Behavior**

### **When App is in Background:**
- ⚠️ **Location Updates**: May be paused by OS (battery optimization)
- ⚠️ **Tracking Storage**: May be paused by OS
- ✅ **Connectivity**: Still monitored
- ✅ **Hours Tracking**: Continues (time calculation, not GPS)

### **When Clocked In:**
- ✅ All tracking active
- ✅ Location every 1 minute
- ✅ Storage every 5 minutes
- ✅ Hours display every 1 second

### **When Clocked Out:**
- ❌ Location updates stop (on those screens)
- ❌ Tracking storage stops
- ❌ Hours display stops
- ✅ Connectivity still monitored

---

## ✅ **Current Status Summary**

| Feature | Status | Frequency | Active When |
|---------|--------|-----------|-------------|
| Location Updates | ✅ Active | 1 minute | On employee screens |
| Connectivity Check | ✅ Active | Real-time | Always |
| Hours Display | ✅ Active | 1 second | When clocked in |
| Tracking Storage | ✅ Active | 5 minutes | When clocked in |

**All systems are operational and working as designed!** 🎉

---

## 🛠️ **Configuration**

All frequencies are hardcoded in the source files. To change:

1. **Location Updates**: Edit `Duration(minutes: 1)` in:
   - `lib/screens/employee_home_screen.dart`
   - `lib/screens/employee_dashboard.dart`
   - `lib/screens/clock_screen.dart`

2. **Tracking Storage**: Edit `Duration(minutes: 5)` in:
   - `lib/services/hours_tracker_service.dart`

3. **Hours Display**: Edit `Duration(seconds: 1)` in:
   - `lib/providers/attendance_provider.dart`

4. **Connectivity**: Event-driven, no configuration needed

---

## 📝 **Notes**

- All timers are properly cleaned up on screen dispose
- Location requests have timeouts to prevent hanging
- Connectivity is event-based (efficient, no polling)
- Hours tracking only runs when clocked in (saves battery)
- Tracking storage only runs when clocked in (saves battery)

**Everything is working efficiently and as intended!** ✅

