# Services Documentation

## Overview

Complete service layer using Provider pattern for state management. All services work together to manage authentication, profiles, sites, and global app state.

## Services Created

### 1. `auth_service.dart`

**Purpose:** Handles Supabase authentication operations only.

**Key Methods:**
- `signInWithEmail()` - Sign in with email/password
- `signUpWithEmail()` - Sign up with email/password
- `signOut()` - Sign out current user
- `refreshSession()` - Refresh auth session
- `currentUser` - Get current authenticated user
- `currentSession` - Get current session

**Note:** This service does NOT handle profiles - that's handled by `AttendanceProfileService`.

---

### 2. `attendance_profile_service.dart`

**Purpose:** Handles all operations on `attendance_profiles` table.

**Key Methods:**
- `getProfileByUserId()` - Get profile by user ID
- `getCurrentUserProfile()` - Get current user's profile
- `createProfile()` - Create new profile
- `updateProfile()` - Update existing profile
- `profileExists()` - Check if profile exists
- `deleteProfile()` - Delete profile

**Usage:**
```dart
final service = AttendanceProfileService();
final profile = await service.getProfileByUserId(userId);
```

---

### 3. `attendance_site_service.dart`

**Purpose:** Handles all operations on `attendance_sites` table.

**Key Methods:**
- `getSiteById()` - Get site by ID
- `getSiteByUserId()` - Get site assigned to user
- `getActiveSites()` - Get all active sites
- `getAllSites()` - Get all sites
- `createSite()` - Create new site
- `updateSite()` - Update existing site
- `deleteSite()` - Delete site

**Usage:**
```dart
final service = AttendanceSiteService();
final site = await service.getSiteById(siteId);
```

---

### 4. `app_state.dart` (Global State Provider)

**Purpose:** Centralized global state management using Provider.

**Manages:**
- Current authenticated user
- Current user profile
- Assigned site
- Current session
- Loading states
- Error states

**Key Features:**
- On login: Automatically fetches profile and loads assigned site
- On signup: Profile is null (redirects to CompleteProfile screen)
- Stores role, site, session globally
- Provides computed getters: `isAdmin`, `isEmployee`, `hasProfile`

**Key Methods:**
- `initialize()` - Initialize app state (checks existing session)
- `signIn()` - Sign in and load profile/site
- `signUp()` - Sign up (profile must be completed separately)
- `signOut()` - Sign out and clear state
- `saveProfile()` - Create or update profile
- `refreshProfileAndSite()` - Refresh profile and site data
- `updateAssignedSite()` - Update user's assigned site

**Usage:**
```dart
// In widget
Consumer<AppState>(
  builder: (context, appState, _) {
    if (appState.isLoading) return CircularProgressIndicator();
    if (!appState.isAuthenticated) return LoginScreen();
    if (!appState.hasProfile) return CompleteProfileScreen();
    return Dashboard();
  },
)
```

---

## Flow Diagram

### Login Flow
```
1. User enters email/password
2. appState.signIn() called
3. authService.signInWithEmail() authenticates
4. appState automatically calls:
   - _profileService.getProfileByUserId() → loads profile
   - _siteService.getSiteById() → loads assigned site (if profile has site)
5. AppState updates with profile, site, role, session
6. Navigation:
   - If no profile → CompleteProfileScreen
   - If admin → AdminDashboard
   - If employee → EmployeeDashboard
```

### Signup Flow
```
1. User enters email/password
2. appState.signUp() called
3. authService.signUpWithEmail() creates account
4. Profile is null (not created yet)
5. Navigation → CompleteProfileScreen
6. User completes profile
7. appState.saveProfile() creates profile
8. Navigation → Dashboard (based on role)
```

### Profile Completion Flow
```
1. User on CompleteProfileScreen
2. Enters name, selects role, optionally selects site
3. appState.saveProfile() called
4. Profile created/updated in database
5. If site selected → site loaded automatically
6. AppState updates
7. Navigation → Dashboard (based on role)
```

---

## Integration with Main App

### main.dart Setup
```dart
MultiProvider(
  providers: [
    ChangeNotifierProvider(create: (_) => AppState()..initialize()),
    // ... other providers
  ],
  child: MaterialApp(...),
)
```

### AuthWrapper Logic
```dart
Consumer<AppState>(
  builder: (context, appState, _) {
    // Loading
    if (appState.isLoading && !appState.isAuthenticated) {
      return LoadingScreen();
    }
    
    // Not authenticated
    if (!appState.isAuthenticated) {
      return LoginScreen();
    }
    
    // No profile → redirect to CompleteProfile
    if (!appState.hasProfile) {
      return CompleteProfileScreen();
    }
    
    // Authenticated with profile → route by role
    if (appState.isAdmin) {
      return AdminDashboard();
    } else {
      return EmployeeDashboard();
    }
  },
)
```

---

## Global State Access

### In Any Widget
```dart
// Read-only access
final appState = Provider.of<AppState>(context);
final profile = appState.currentProfile;
final site = appState.assignedSite;
final role = appState.userRole;

// With updates
Consumer<AppState>(
  builder: (context, appState, _) {
    return Text(appState.currentProfile?.name ?? 'No profile');
  },
)

// Actions (no rebuild)
final appState = Provider.of<AppState>(context, listen: false);
await appState.signOut();
```

---

## Key Benefits

✅ **Centralized State** - All auth/profile/site data in one place  
✅ **Automatic Loading** - Profile and site loaded on login  
✅ **Type Safety** - Strongly typed models  
✅ **Error Handling** - Errors stored in AppState  
✅ **Reactive** - UI updates automatically via Provider  
✅ **Separation of Concerns** - Services handle data, AppState handles state  

---

## Files Updated

- `lib/main.dart` - Uses AppState instead of AuthProvider
- `lib/screens/login_screen.dart` - Uses AppState
- `lib/screens/complete_profile_screen.dart` - New screen for profile completion
- `lib/screens/employee_dashboard.dart` - Uses AppState
- `lib/screens/admin_dashboard.dart` - Uses AppState
- `lib/screens/clock_screen.dart` - Uses AppState

All screens now access global state through AppState provider.

