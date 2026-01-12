-- ============================================
-- Migration: Update 'employee' role to 'student'
-- ============================================
-- This script updates the database schema and existing data
-- to change the role from 'employee' to 'student'

-- Step 1: Update existing records in attendance_profiles
UPDATE attendance_profiles
SET role = 'student'
WHERE role = 'employee';

-- Step 2: Drop the old CHECK constraint (PostgreSQL auto-generates constraint names)
-- First, find the constraint name:
-- SELECT conname FROM pg_constraint WHERE conrelid = 'attendance_profiles'::regclass AND contype = 'c';
-- Then drop it. For now, we'll try common names:

-- Try to drop constraint (may need to find exact name first)
DO $$
DECLARE
    constraint_name text;
BEGIN
    -- Find the constraint name
    SELECT conname INTO constraint_name
    FROM pg_constraint
    WHERE conrelid = 'attendance_profiles'::regclass
    AND contype = 'c'
    AND pg_get_constraintdef(oid) LIKE '%employee%';
    
    -- Drop if found
    IF constraint_name IS NOT NULL THEN
        EXECUTE 'ALTER TABLE attendance_profiles DROP CONSTRAINT ' || constraint_name;
    END IF;
END $$;

-- Step 3: Add new CHECK constraint with 'student' instead of 'employee'
ALTER TABLE attendance_profiles
ADD CONSTRAINT attendance_profiles_role_check 
CHECK (role IN ('admin', 'student'));

-- Step 4: Verify the update
SELECT 
    role,
    COUNT(*) as count
FROM attendance_profiles
GROUP BY role
ORDER BY role;

-- ============================================
-- END OF MIGRATION
-- ============================================

