-- ============================================
-- Diagnostic Script for Auth User Creation Error
-- ============================================
-- Run this in Supabase SQL Editor to diagnose the issue
-- ============================================

-- ============================================
-- 1. Check for triggers on auth.users
-- ============================================
SELECT 
    trigger_name,
    event_manipulation,
    event_object_table,
    action_statement,
    action_timing
FROM information_schema.triggers
WHERE event_object_schema = 'auth'
AND event_object_table = 'users'
ORDER BY trigger_name;

-- ============================================
-- 2. Check for functions that might be called on user creation
-- ============================================
SELECT 
    routine_name,
    routine_type,
    routine_definition
FROM information_schema.routines
WHERE routine_schema = 'public'
AND (
    routine_definition ILIKE '%auth.users%'
    OR routine_definition ILIKE '%on_auth_user_created%'
    OR routine_definition ILIKE '%handle_new_user%'
)
ORDER BY routine_name;

-- ============================================
-- 3. Check foreign key constraints on auth.users
-- ============================================
SELECT
    tc.constraint_name,
    tc.table_name,
    kcu.column_name,
    ccu.table_name AS foreign_table_name,
    ccu.column_name AS foreign_column_name
FROM information_schema.table_constraints AS tc
JOIN information_schema.key_column_usage AS kcu
    ON tc.constraint_name = kcu.constraint_name
JOIN information_schema.constraint_column_usage AS ccu
    ON ccu.constraint_name = tc.constraint_name
WHERE tc.constraint_type = 'FOREIGN KEY'
AND ccu.table_schema = 'auth'
AND ccu.table_name = 'users';

-- ============================================
-- 4. Check if there are any database hooks/webhooks
-- ============================================
-- Note: Webhooks are configured in Supabase Dashboard, not in SQL
-- Check: Dashboard -> Database -> Webhooks

-- ============================================
-- 5. Test if we can query auth.users (should work)
-- ============================================
SELECT COUNT(*) as user_count FROM auth.users;

-- ============================================
-- 6. Check for any problematic constraints on our tables
-- ============================================
SELECT
    conname AS constraint_name,
    conrelid::regclass AS table_name,
    contype AS constraint_type
FROM pg_constraint
WHERE conrelid::regclass::text IN (
    'attendance_profiles',
    'attendance_sites',
    'attendance_face_enrollments',
    'attendance_logs'
)
ORDER BY table_name, constraint_name;

-- ============================================
-- 7. Verify permissions on auth schema
-- ============================================
SELECT 
    grantee,
    privilege_type
FROM information_schema.role_table_grants
WHERE table_schema = 'auth'
AND table_name = 'users';

-- ============================================
-- END OF DIAGNOSTIC SCRIPT
-- ============================================
-- After running this, check the results:
-- 1. If you see triggers on auth.users, they might be failing
-- 2. If you see functions, check if they have errors
-- 3. Check the Supabase Dashboard -> Logs -> Postgres Logs for detailed errors
-- ============================================

