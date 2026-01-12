-- ============================================
-- Fix handle_new_user() Function
-- ============================================
-- This function is triggered when a new user is created in auth.users
-- It automatically creates a profile in attendance_profiles
-- Updated to include is_active column and handle conflicts properly
-- ============================================

-- Drop and recreate the function with proper error handling
DROP FUNCTION IF EXISTS public.handle_new_user() CASCADE;

CREATE OR REPLACE FUNCTION public.handle_new_user()
    RETURNS trigger
    LANGUAGE 'plpgsql'
    COST 100
    VOLATILE NOT LEAKPROOF SECURITY DEFINER
    SET search_path = public
AS $BODY$
BEGIN
  -- Insert profile with default values
  -- on conflict do nothing to prevent duplicate key errors
  INSERT INTO public.attendance_profiles (user_id, name, role, is_active)
  VALUES (
    NEW.id,
    COALESCE(NULLIF(SPLIT_PART(NEW.email, '@', 1), ''), 'New User'),
    'student',
    true  -- Default to active
  )
  ON CONFLICT (user_id) DO NOTHING;

  RETURN NEW;
EXCEPTION
  WHEN OTHERS THEN
    -- Log the error but don't fail the user creation
    -- This allows user creation to succeed even if profile creation fails
    RAISE WARNING 'handle_new_user failed for user %: %', NEW.id, SQLERRM;
    RETURN NEW;
END;
$BODY$;

-- Set owner
ALTER FUNCTION public.handle_new_user()
    OWNER TO postgres;

-- Grant execute permissions
GRANT EXECUTE ON FUNCTION public.handle_new_user() TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.handle_new_user() TO anon;
GRANT EXECUTE ON FUNCTION public.handle_new_user() TO authenticated;
GRANT EXECUTE ON FUNCTION public.handle_new_user() TO postgres;
GRANT EXECUTE ON FUNCTION public.handle_new_user() TO service_role;

-- ============================================
-- Recreate the trigger if it doesn't exist
-- ============================================
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;

CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_new_user();

-- ============================================
-- Verify the function and trigger
-- ============================================
DO $$
BEGIN
    -- Check if function exists
    IF EXISTS (
        SELECT 1 
        FROM pg_proc p
        JOIN pg_namespace n ON p.pronamespace = n.oid
        WHERE n.nspname = 'public' 
        AND p.proname = 'handle_new_user'
    ) THEN
        RAISE NOTICE 'Function handle_new_user() created successfully';
    ELSE
        RAISE EXCEPTION 'Function handle_new_user() was not created';
    END IF;

    -- Check if trigger exists
    IF EXISTS (
        SELECT 1
        FROM pg_trigger t
        JOIN pg_class c ON t.tgrelid = c.oid
        JOIN pg_namespace n ON c.relnamespace = n.oid
        WHERE n.nspname = 'auth'
        AND c.relname = 'users'
        AND t.tgname = 'on_auth_user_created'
    ) THEN
        RAISE NOTICE 'Trigger on_auth_user_created created successfully';
    ELSE
        RAISE WARNING 'Trigger on_auth_user_created was not created - you may need to create it manually';
    END IF;
END $$;

