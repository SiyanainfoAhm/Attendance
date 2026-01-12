-- ============================================
-- Fix: Update attendance_logs CHECK constraint
-- ============================================
-- The constraint currently only allows 'IN' or 'OUT'
-- But TRACKING records should NOT go to attendance_logs
-- However, we'll update the constraint to be more flexible
-- and fix the code to prevent TRACKING from being inserted

-- Step 1: Drop the old CHECK constraint
DO $$
DECLARE
    constraint_name text;
BEGIN
    -- Find the constraint name
    SELECT conname INTO constraint_name
    FROM pg_constraint
    WHERE conrelid = 'attendance_logs'::regclass
    AND contype = 'c'
    AND pg_get_constraintdef(oid) LIKE '%punch_type%';
    
    -- Drop if found
    IF constraint_name IS NOT NULL THEN
        EXECUTE 'ALTER TABLE attendance_logs DROP CONSTRAINT ' || constraint_name;
        RAISE NOTICE 'Dropped constraint: %', constraint_name;
    ELSE
        RAISE NOTICE 'Constraint not found, may have different name';
    END IF;
END $$;

-- Step 2: Add new CHECK constraint (still only allow IN/OUT for attendance_logs)
-- TRACKING records should go to attendance_tracking table, not attendance_logs
ALTER TABLE attendance_logs
ADD CONSTRAINT attendance_logs_punch_type_check 
CHECK (punch_type IN ('IN', 'OUT'));

-- ============================================
-- END OF FIX
-- ============================================

