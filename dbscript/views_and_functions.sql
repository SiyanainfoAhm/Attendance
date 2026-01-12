-- ============================================
-- Attendance Demo App - Views and Functions
-- Supabase/PostgreSQL
-- ============================================

-- ============================================
-- VIEW: attendance_v_today_logs
-- ============================================

CREATE OR REPLACE VIEW attendance_v_today_logs AS
SELECT 
    al.id,
    al.user_id,
    ap.name,
    ap.role,
    asites.name AS site_name,
    al.punch_type,
    al.geo_status,
    al.face_status,
    al.is_offline,
    al.is_mock_location,
    al.time_utc,
    al.lat,
    al.lng,
    al.accuracy_m,
    al.proof_url,
    al.device_id,
    al.remarks,
    al.created_at
FROM attendance_logs al
LEFT JOIN attendance_profiles ap ON al.user_id = ap.user_id
LEFT JOIN attendance_sites asites ON ap.assigned_site_id = asites.id
WHERE DATE(al.time_utc) = CURRENT_DATE;

-- ============================================
-- VIEW: attendance_v_flagged_logs
-- ============================================

CREATE OR REPLACE VIEW attendance_v_flagged_logs AS
SELECT 
    al.id,
    al.user_id,
    ap.name,
    ap.role,
    asites.name AS site_name,
    al.punch_type,
    al.geo_status,
    al.face_status,
    al.is_offline,
    al.is_mock_location,
    al.time_utc,
    al.lat,
    al.lng,
    al.accuracy_m,
    al.proof_url,
    al.device_id,
    al.remarks,
    al.created_at
FROM attendance_logs al
LEFT JOIN attendance_profiles ap ON al.user_id = ap.user_id
LEFT JOIN attendance_sites asites ON ap.assigned_site_id = asites.id
WHERE al.is_mock_location = true
   OR al.geo_status = 'outside'
   OR al.is_offline = true;

-- ============================================
-- FUNCTION: attendance_get_dashboard_stats()
-- ============================================

CREATE OR REPLACE FUNCTION attendance_get_dashboard_stats(p_site_id uuid DEFAULT NULL)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
STABLE
AS $$
DECLARE
    v_total_today integer;
    v_total_flagged_today integer;
    v_total_clockins_today integer;
    v_total_clockouts_today integer;
    v_inside_count integer;
    v_outside_count integer;
    v_result jsonb;
BEGIN
    -- Total unique users who punched in today (optionally filtered by site)
    SELECT COUNT(DISTINCT al.user_id) INTO v_total_today
    FROM attendance_logs al
    LEFT JOIN attendance_profiles ap ON al.user_id = ap.user_id
    WHERE DATE(al.time_utc) = CURRENT_DATE
      AND (p_site_id IS NULL OR ap.assigned_site_id = p_site_id)
      AND al.punch_type = 'IN';

    -- Total flagged logs today (optionally filtered by site)
    SELECT COUNT(*) INTO v_total_flagged_today
    FROM attendance_logs al
    LEFT JOIN attendance_profiles ap ON al.user_id = ap.user_id
    WHERE DATE(al.time_utc) = CURRENT_DATE
      AND (p_site_id IS NULL OR ap.assigned_site_id = p_site_id)
      AND (al.is_mock_location = true
           OR al.geo_status = 'outside'
           OR al.is_offline = true);

    -- Total clock-ins today (optionally filtered by site)
    SELECT COUNT(*) INTO v_total_clockins_today
    FROM attendance_logs al
    LEFT JOIN attendance_profiles ap ON al.user_id = ap.user_id
    WHERE DATE(al.time_utc) = CURRENT_DATE
      AND (p_site_id IS NULL OR ap.assigned_site_id = p_site_id)
      AND al.punch_type = 'IN';

    -- Total clock-outs today (optionally filtered by site)
    SELECT COUNT(*) INTO v_total_clockouts_today
    FROM attendance_logs al
    LEFT JOIN attendance_profiles ap ON al.user_id = ap.user_id
    WHERE DATE(al.time_utc) = CURRENT_DATE
      AND (p_site_id IS NULL OR ap.assigned_site_id = p_site_id)
      AND al.punch_type = 'OUT';

    -- Inside geofence count: distinct students who have at least one "inside" log today (optionally filtered by site)
    SELECT COUNT(DISTINCT al.user_id) INTO v_inside_count
    FROM attendance_logs al
    LEFT JOIN attendance_profiles ap ON al.user_id = ap.user_id
    WHERE DATE(al.time_utc) = CURRENT_DATE
      AND (p_site_id IS NULL OR ap.assigned_site_id = p_site_id)
      AND al.geo_status = 'inside';

    -- Outside geofence count: distinct students who have at least one "outside" log today (optionally filtered by site)
    SELECT COUNT(DISTINCT al.user_id) INTO v_outside_count
    FROM attendance_logs al
    LEFT JOIN attendance_profiles ap ON al.user_id = ap.user_id
    WHERE DATE(al.time_utc) = CURRENT_DATE
      AND (p_site_id IS NULL OR ap.assigned_site_id = p_site_id)
      AND al.geo_status = 'outside';

    -- Build JSON result
    v_result := jsonb_build_object(
        'total_today', v_total_today,
        'total_flagged_today', v_total_flagged_today,
        'total_clockins_today', v_total_clockins_today,
        'total_clockouts_today', v_total_clockouts_today,
        'inside_count', v_inside_count,
        'outside_count', v_outside_count
    );

    RETURN v_result;
END;
$$;

-- ============================================
-- FUNCTION: attendance_get_flagged_logs_count()
-- ============================================

CREATE OR REPLACE FUNCTION attendance_get_flagged_logs_count()
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
STABLE
AS $$
DECLARE
    v_count integer;
BEGIN
    SELECT COUNT(*) INTO v_count
    FROM attendance_logs
    WHERE is_mock_location = true
       OR geo_status = 'outside'
       OR is_offline = true;
    
    RETURN v_count;
END;
$$;

-- ============================================
-- GRANT PERMISSIONS
-- ============================================

-- Grant SELECT access to authenticated users
GRANT SELECT ON attendance_v_today_logs TO authenticated;
GRANT SELECT ON attendance_v_flagged_logs TO authenticated;

-- ============================================
-- END OF SCRIPT
-- ============================================

