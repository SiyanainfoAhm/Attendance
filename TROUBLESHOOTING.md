# Troubleshooting Auth User Creation Error (500)

## Error: "Database error saving new user"

This error occurs at the database level when Supabase tries to create a user in `auth.users`. Here's how to diagnose and fix it:

## Step 1: Run Diagnostic Script

1. Open Supabase Dashboard → SQL Editor
2. Run `dbscript/diagnose_auth_error.sql`
3. Check the results for:
   - Triggers on `auth.users`
   - Functions that might be called on user creation
   - Foreign key constraints

## Step 2: Check Supabase Logs

1. Go to Supabase Dashboard → Logs → Postgres Logs
2. Look for errors around the time you tried to sign up
3. The logs will show the exact database error

## Step 3: Common Causes and Fixes

### Cause 1: Database Trigger Failing

**Symptoms:** Diagnostic script shows triggers on `auth.users`

**Fix:**
1. Check the trigger definition in Supabase Dashboard → Database → Triggers
2. Temporarily disable the trigger to test:
   ```sql
   ALTER TABLE auth.users DISABLE TRIGGER <trigger_name>;
   ```
3. Try signing up again
4. If it works, fix the trigger logic
5. Re-enable the trigger:
   ```sql
   ALTER TABLE auth.users ENABLE TRIGGER <trigger_name>;
   ```

### Cause 2: Database Function Failing

**Symptoms:** Diagnostic script shows functions that reference `auth.users`

**Fix:**
1. Check the function definition in Supabase Dashboard → Database → Functions
2. Look for syntax errors or missing dependencies
3. Fix the function or temporarily disable it

### Cause 3: Foreign Key Constraint Issue

**Symptoms:** Foreign keys pointing to `auth.users` might be causing issues

**Fix:**
- Our foreign keys use `ON DELETE CASCADE` which should be fine
- Verify all tables exist: `attendance_profiles`, `attendance_sites`, etc.

### Cause 4: Missing Permissions

**Fix:**
Run `dbscript/fix_auth_issue.sql` which grants necessary permissions.

### Cause 5: Email Confirmation Required

**Symptoms:** User is created but can't sign in

**Fix:**
1. Go to Supabase Dashboard → Authentication → Settings
2. Check "Enable email confirmations"
3. For testing, you can disable this temporarily
4. Or check the email inbox for confirmation links

## Step 4: Check Supabase Project Settings

1. Go to Supabase Dashboard → Settings → API
2. Verify your project is active and not paused
3. Check if there are any quota limits reached

## Step 5: Verify Database Schema

Make sure you've run all SQL scripts in order:
1. ✅ `dbscript/schema.sql`
2. ✅ `dbscript/rls_policies.sql` (updated with INSERT policy)
3. ✅ `dbscript/views_and_functions.sql`
4. ✅ `dbscript/fix_auth_issue.sql`

## Step 6: Test with Supabase CLI (Optional)

If you have Supabase CLI installed:
```bash
supabase db reset
supabase db push
```

## Still Not Working?

1. Check Supabase Status: https://status.supabase.com/
2. Check your Supabase project logs for detailed errors
3. Try creating a user directly in Supabase Dashboard → Authentication → Users → Add User
4. If that works, the issue is with the signup flow, not the database

## Quick Test

Try creating a user manually in Supabase Dashboard:
1. Go to Authentication → Users
2. Click "Add User"
3. Enter email and password
4. If this fails with the same error, it's definitely a database issue
5. If this works, the issue is in the Flutter app code

