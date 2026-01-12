-- ============================================
-- Fix Auth User Creation Issue
-- ============================================
-- This script addresses common issues that prevent user creation
-- Run this in Supabase SQL Editor if you're getting "Database error saving new user"
-- ============================================

-- ============================================
-- 1. Add INSERT policy for attendance_profiles
-- ============================================
-- Users need to be able to INSERT their own profile after signup
-- This might be missing and causing issues

CREATE POLICY IF NOT EXISTS "Users can insert own profile"
ON attendance_profiles
FOR INSERT
TO authenticated
WITH CHECK (user_id = auth.uid());

-- ============================================
-- 2. Check for any problematic triggers
-- ============================================
-- If you have custom triggers on auth.users, they might be failing
-- Check Supabase Dashboard -> Database -> Triggers for any triggers on auth.users

-- ============================================
-- 3. Verify foreign key constraints are valid
-- ============================================
-- The foreign keys should be fine, but let's verify the tables exist

DO $$
BEGIN
    -- Check if attendance_sites exists
    IF NOT EXISTS (SELECT FROM pg_tables WHERE schemaname = 'public' AND tablename = 'attendance_sites') THEN
        RAISE EXCEPTION 'Table attendance_sites does not exist. Please run schema.sql first.';
    END IF;
    
    -- Check if attendance_profiles exists
    IF NOT EXISTS (SELECT FROM pg_tables WHERE schemaname = 'public' AND tablename = 'attendance_profiles') THEN
        RAISE EXCEPTION 'Table attendance_profiles does not exist. Please run schema.sql first.';
    END IF;
    
    RAISE NOTICE 'All required tables exist.';
END $$;

-- ============================================
-- 4. Grant necessary permissions
-- ============================================
-- Ensure authenticated role has necessary permissions

GRANT USAGE ON SCHEMA public TO authenticated;
GRANT ALL ON attendance_profiles TO authenticated;
GRANT ALL ON attendance_sites TO authenticated;
GRANT ALL ON attendance_face_enrollments TO authenticated;
GRANT ALL ON attendance_logs TO authenticated;

-- ============================================
-- END OF SCRIPT
-- ============================================

