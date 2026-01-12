-- ============================================
-- Temporarily Disable Triggers (if any exist)
-- ============================================
-- WARNING: Only run this if you find triggers in the diagnostic script
-- This is a temporary fix to test if triggers are causing the issue
-- ============================================

-- List all triggers on auth.users first
SELECT 
    trigger_name,
    'ALTER TABLE auth.users DISABLE TRIGGER ' || trigger_name || ';' AS disable_command
FROM information_schema.triggers
WHERE event_object_schema = 'auth'
AND event_object_table = 'users';

-- ============================================
-- If you need to disable a specific trigger, use:
-- ALTER TABLE auth.users DISABLE TRIGGER <trigger_name>;
-- ============================================
-- To re-enable later:
-- ALTER TABLE auth.users ENABLE TRIGGER <trigger_name>;
-- ============================================

