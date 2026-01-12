-- ============================================
-- Function to get user form data efficiently
-- ============================================
-- This function returns:
-- 1. List of active sites
-- 2. User email (if userId is provided)
-- All in a single call for better performance
-- ============================================

-- Drop the function if it exists (to ensure clean recreation)
DROP FUNCTION IF EXISTS public.attendance_get_user_form_data(uuid);

-- Create the function with correct column names
CREATE FUNCTION public.attendance_get_user_form_data(
  p_user_id uuid DEFAULT NULL
)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_result json;
  v_sites json;
  v_user_email text;
BEGIN
  -- Get active sites
  SELECT json_agg(
    json_build_object(
      'id', id,
      'name', name,
      'lat', lat,
      'lng', lng,
      'radius_m', radius_m,
      'is_active', is_active,
      'created_at', created_at
    )
    ORDER BY name
  )
  INTO v_sites
  FROM attendance_sites
  WHERE is_active = true;

  -- If no sites found, return empty array
  IF v_sites IS NULL THEN
    v_sites := '[]'::json;
  END IF;

  -- Get user email if userId is provided (for edit mode)
  IF p_user_id IS NOT NULL THEN
    SELECT email INTO v_user_email
    FROM auth.users
    WHERE id = p_user_id;
  END IF;

  -- Build result object
  v_result := json_build_object(
    'sites', v_sites,
    'user_email', v_user_email
  );

  RETURN v_result;
END;
$$;

-- Grant execute permission
GRANT EXECUTE ON FUNCTION public.attendance_get_user_form_data(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.attendance_get_user_form_data(uuid) TO service_role;

-- Add comment
COMMENT ON FUNCTION public.attendance_get_user_form_data(uuid) IS 
'Returns active sites and optionally user email for user form. Pass user_id for edit mode, NULL for create mode.';

