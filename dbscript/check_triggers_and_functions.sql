-- ============================================
-- Check for Triggers and Functions on auth.users
-- ============================================
-- This will help identify what's blocking user creation
-- ============================================

-- 1. Check ALL triggers on auth.users
SELECT 
    trigger_name,
    event_manipulation,
    action_timing,
    action_statement,
    action_orientation
FROM information_schema.triggers
WHERE event_object_schema = 'auth'
AND event_object_table = 'users'
ORDER BY trigger_name;

-- 2. Check for functions in public schema that might be called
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
    OR routine_definition ILIKE '%new_user%'
    OR routine_name ILIKE '%user%'
)
ORDER BY routine_name;

-- 3. Check for database hooks (these are in Supabase Dashboard, not SQL)
-- Go to: Database -> Webhooks to check manually

-- 4. Check if there are any constraints preventing user creation
SELECT
    conname AS constraint_name,
    contype AS constraint_type,
    pg_get_constraintdef(oid) AS constraint_definition
FROM pg_constraint
WHERE conrelid = 'auth.users'::regclass;

-- 5. Check the most recent Postgres logs (last 10 errors)
-- Note: This requires access to Supabase logs
-- Go to: Dashboard -> Logs -> Postgres Logs

-- ============================================
-- If you find triggers, you can temporarily disable them:
-- ============================================
-- ALTER TABLE auth.users DISABLE TRIGGER <trigger_name>;
-- ============================================

