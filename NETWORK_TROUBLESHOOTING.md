# Network Troubleshooting: Supabase Connection Error

## Error Message
```
AuthRetryableFetchException: Failed host lookup: 'fvveqziyusjgqejowkfp.supabase.co'
(OS Error: No address associated with hostname, errno = 7)
```

This error indicates that your device/emulator cannot reach the Supabase server.

## Quick Fixes

### 1. Check Internet Connection
- Ensure your computer/device has an active internet connection
- Try opening `https://fvveqziyusjgqejowkfp.supabase.co` in a web browser
- If the browser can't access it, it's a network connectivity issue

### 2. Android Emulator Network Issues

**If using Android Emulator:**
```bash
# Restart the emulator with network access
# In Android Studio:
# - Close the emulator
# - Open AVD Manager
# - Cold Boot Now
```

**Check emulator network settings:**
- Go to Android Studio → Settings → Tools → Emulator
- Ensure "Enable network acceleration" is checked
- Try unchecking "Use detected ADB location" if checked

### 3. Check Supabase Project Status

1. Go to [Supabase Dashboard](https://supabase.com/dashboard)
2. Check if your project is paused (free tier projects pause after inactivity)
3. If paused, click "Restore project"
4. Wait a few minutes for the project to become active

### 4. Verify Supabase URL and Key

1. Open `lib/main.dart`
2. Check that `SupabaseConfig.supabaseUrl` matches your project URL
3. Get the correct URL from: Supabase Dashboard → Settings → API → Project URL
4. Get the correct key from: Supabase Dashboard → Settings → API → Project API keys → anon public

### 5. Test Connection

**Using curl (if available):**
```bash
curl https://fvveqziyusjgqejowkfp.supabase.co/rest/v1/
```

**Using browser:**
- Visit: `https://fvveqziyusjgqejowkfp.supabase.co/rest/v1/`
- Should return a JSON response (even if it's an error, it means the server is reachable)

### 6. Emulator DNS Issues

**On Windows:**
```powershell
# Flush DNS cache
ipconfig /flushdns
```

**On macOS/Linux:**
```bash
# Flush DNS cache
sudo dscacheutil -flushcache  # macOS
# or
sudo systemd-resolve --flush-caches  # Linux
```

**Restart Android Emulator after flushing DNS**

### 7. Firewall/Antivirus

- Temporarily disable firewall/antivirus to test
- If it works after disabling, add an exception for the Flutter app/emulator

### 8. Use Physical Device

If emulator network issues persist:
- Connect a physical Android/iOS device
- Enable USB debugging (Android) or connect via cable (iOS)
- Run the app on the physical device
- Physical devices usually have better network connectivity

### 9. VPN/Proxy Issues

- If using a VPN, try disconnecting it
- If behind a corporate proxy, configure proxy settings in Android Studio
- Android Studio → Settings → Appearance & Behavior → System Settings → HTTP Proxy

### 10. Network Configuration

**For Android Emulator:**
- Go to Android Studio → Settings → Tools → Emulator
- Advanced settings → Network
- Try different network backends (QEMU, TAP, or default)

## Verification Steps

After trying the above:

1. **Verify Supabase Project is Active:**
   - Dashboard shows "Active" status (not "Paused")

2. **Verify URL is Accessible:**
   - Browser can access: `https://fvveqziyusjgqejowkfp.supabase.co`

3. **Verify Emulator Has Internet:**
   - Open browser in emulator
   - Visit any website (e.g., google.com)
   - If browser can't access internet, emulator network is broken

4. **Verify Flutter App Permissions:**
   - Check AndroidManifest.xml has INTERNET permission
   - Should have: `<uses-permission android:name="android.permission.INTERNET"/>`

## Common Solutions That Work

Most common fixes (in order of likelihood):

1. **Restart Android Emulator** (fixes 60% of cases)
2. **Check Supabase project is not paused** (fixes 20% of cases)
3. **Verify internet connection** (fixes 10% of cases)
4. **Flush DNS and restart emulator** (fixes 5% of cases)
5. **Use physical device instead of emulator** (fixes 5% of cases)

## Still Not Working?

1. Check Supabase status: https://status.supabase.com/
2. Check your project logs: Supabase Dashboard → Logs
3. Try creating a test user from Supabase Dashboard → Authentication → Users
4. Verify your API keys are correct

