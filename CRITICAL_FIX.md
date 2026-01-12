# Critical Fix: User Creation Error (500)

## Problem
Both manual user creation (via Supabase Dashboard) and app signup are failing with:
- **Error**: "Database error creating new user" / "Database error saving new user"
- **Status Code**: 500

This confirms it's a **database-level issue**, not a Flutter app issue.

## Immediate Steps

### Step 1: Check Postgres Logs (MOST IMPORTANT)

1. Go to **Supabase Dashboard → Logs → Postgres Logs**
2. Look for errors around the time you tried to create a user
3. The logs will show the **exact database error** - this is crucial!
4. Share the exact error message you see

### Step 2: Check for Database Triggers

1. Run `dbscript/check_triggers_and_functions.sql` in SQL Editor
2. Look for any triggers on `auth.users`
3. If you find triggers, they might be failing

### Step 3: Check Database Webhooks

1. Go to **Supabase Dashboard → Database → Webhooks**
2. Check if any webhooks are configured
3. Temporarily disable them to test

### Step 4: Check Database Functions

1. Go to **Supabase Dashboard → Database → Functions**
2. Look for any Edge Functions or Database Functions
3. Check if any are configured to run on user creation

### Step 5: Run Comprehensive Fix

1. Run `dbscript/fix_user_creation.sql` in SQL Editor
2. This will:
   - Verify all tables exist
   - Grant necessary permissions
   - Ensure INSERT policy exists
   - Verify RLS configuration

## Common Causes

### 1. Database Trigger Failing
- **Symptom**: Diagnostic script shows triggers on `auth.users`
- **Fix**: Temporarily disable the trigger:
  ```sql
  ALTER TABLE auth.users DISABLE TRIGGER <trigger_name>;
  ```
- **Test**: Try creating a user manually
- **If it works**: The trigger is the problem - fix its logic

### 2. Database Function/Hook Failing
- **Symptom**: Functions found in diagnostic script
- **Fix**: Check the function definition for errors
- **Test**: Temporarily disable or fix the function

### 3. Missing Permissions
- **Symptom**: Permission errors in logs
- **Fix**: Run `dbscript/fix_user_creation.sql` which grants all necessary permissions

### 4. RLS Policy Issue
- **Symptom**: Policy errors in logs
- **Fix**: The fix script ensures INSERT policy exists

### 5. Database Corruption/Configuration
- **Symptom**: Generic database errors
- **Fix**: Contact Supabase support or try resetting the database

## What to Share

After checking the above, please share:

1. **Exact error from Postgres Logs** (most important!)
2. **Any triggers found** on `auth.users`
3. **Any functions found** that reference `auth.users`
4. **Any webhooks configured** in Database → Webhooks
5. **Result of running** `dbscript/fix_user_creation.sql`

## Quick Test After Fix

1. Try creating a user manually in Dashboard → Authentication → Users
2. If it works, try signing up from the app
3. If both work, the issue is resolved!

## If Nothing Works

1. Check Supabase Status: https://status.supabase.com/
2. Check if your project is paused or has quota limits
3. Contact Supabase Support with:
   - Your project URL
   - The exact error from Postgres Logs
   - The results of the diagnostic scripts

