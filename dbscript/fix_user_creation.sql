-- ============================================
-- Comprehensive Fix for User Creation Error
-- ============================================
-- Run this AFTER checking for triggers/functions
-- ============================================

-- Step 1: Ensure all required tables exist and are accessible
DO $$
BEGIN
    -- Verify tables exist
    IF NOT EXISTS (SELECT FROM pg_tables WHERE schemaname = 'public' AND tablename = 'attendance_sites') THEN
        RAISE EXCEPTION 'Table attendance_sites does not exist. Run schema.sql first.';
    END IF;
    
    IF NOT EXISTS (SELECT FROM pg_tables WHERE schemaname = 'public' AND tablename = 'attendance_profiles') THEN
        RAISE EXCEPTION 'Table attendance_profiles does not exist. Run schema.sql first.';
    END IF;
    
    RAISE NOTICE 'All required tables exist.';
END $$;

-- Step 2: Grant necessary permissions to authenticated role
GRANT USAGE ON SCHEMA public TO authenticated;
GRANT ALL ON ALL TABLES IN SCHEMA public TO authenticated;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO authenticated;

-- Step 3: Ensure INSERT policy exists for attendance_profiles
DROP POLICY IF EXISTS "Users can insert own profile" ON attendance_profiles;
CREATE POLICY "Users can insert own profile"
ON attendance_profiles
FOR INSERT
TO authenticated
WITH CHECK (user_id = auth.uid());

-- Step 4: Check if there are any problematic foreign key constraints
-- Our foreign keys should be fine, but let's verify
DO $$
DECLARE
    fk_count INTEGER;
BEGIN
    SELECT COUNT(*) INTO fk_count
    FROM information_schema.table_constraints
    WHERE constraint_type = 'FOREIGN KEY'
    AND table_schema = 'public'
    AND constraint_name LIKE '%auth_users%';
    
    RAISE NOTICE 'Found % foreign key constraints referencing auth.users', fk_count;
END $$;

-- Step 5: Verify RLS is properly configured
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_policies 
        WHERE schemaname = 'public' 
        AND tablename = 'attendance_profiles'
        AND policyname = 'Users can insert own profile'
    ) THEN
        RAISE EXCEPTION 'INSERT policy for attendance_profiles is missing!';
    END IF;
    
    RAISE NOTICE 'RLS policies are properly configured.';
END $$;

-- ============================================
-- IMPORTANT: Check Supabase Dashboard
-- ============================================
-- 1. Go to Database -> Webhooks
--    - Check if any webhooks are configured for user creation
--    - Temporarily disable them to test
--
-- 2. Go to Database -> Functions
--    - Check for any Edge Functions or Database Functions
--    - Look for functions that trigger on user creation
--
-- 3. Go to Logs -> Postgres Logs
--    - Look for the EXACT error message when creating a user
--    - This will tell us what's actually failing
-- ============================================

