-- ============================================
-- Create Required Views for Attendance App
-- ============================================
-- Run this script in Supabase SQL Editor to create the views
-- These views are required for admin dashboard functionality

-- ============================================
-- VIEW: attendance_v_today_logs
-- ============================================
-- Shows all attendance logs from today with user and site information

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

-- Grant access to authenticated users
GRANT SELECT ON attendance_v_today_logs TO authenticated;

-- ============================================
-- VIEW: attendance_v_flagged_logs
-- ============================================
-- Shows all flagged logs (mock location, outside geofence, or offline)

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

-- Grant access to authenticated users
GRANT SELECT ON attendance_v_flagged_logs TO authenticated;

-- ============================================
-- Verify Views Created
-- ============================================
-- Run this to verify the views were created:
-- SELECT table_name FROM information_schema.views 
-- WHERE table_schema = 'public' 
-- AND table_name IN ('attendance_v_today_logs', 'attendance_v_flagged_logs');

-- ============================================
-- END OF SCRIPT
-- ============================================

