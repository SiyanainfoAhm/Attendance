-- ============================================
-- Attendance Demo App - Database Schema
-- Supabase/PostgreSQL
-- ============================================

-- ============================================
-- TABLE: attendance_sites
-- ============================================
CREATE TABLE IF NOT EXISTS attendance_sites (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    name text NOT NULL UNIQUE,
    lat double precision NOT NULL,
    lng double precision NOT NULL,
    radius_m integer NOT NULL DEFAULT 200,
    is_active boolean DEFAULT true,
    created_at timestamptz DEFAULT now()
);

-- ============================================
-- TABLE: attendance_profiles
-- ============================================
CREATE TABLE IF NOT EXISTS attendance_profiles (
    user_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    name text NOT NULL,
    role text NOT NULL CHECK (role IN ('admin', 'student')),
    assigned_site_id uuid REFERENCES attendance_sites(id),
    is_active boolean DEFAULT true,
    created_at timestamptz DEFAULT now(),
    updated_at timestamptz DEFAULT now()
);

-- ============================================
-- TABLE: attendance_face_enrollments
-- ============================================
CREATE TABLE IF NOT EXISTS attendance_face_enrollments (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    enrolled_photo_url text NOT NULL,
    created_at timestamptz DEFAULT now()
);

-- ============================================
-- TABLE: attendance_logs
-- ============================================
CREATE TABLE IF NOT EXISTS attendance_logs (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    punch_type text NOT NULL CHECK (punch_type IN ('IN', 'OUT')),
    time_utc timestamptz NOT NULL,
    lat double precision,
    lng double precision,
    accuracy_m double precision,
    geo_status text CHECK (geo_status IN ('inside', 'outside')),
    face_status text CHECK (face_status IN ('passed', 'failed', 'skipped')),
    is_offline boolean DEFAULT false,
    is_mock_location boolean DEFAULT false,
    proof_url text,
    device_id text,
    remarks text,
    created_at timestamptz DEFAULT now()
);

-- ============================================
-- INDEXES
-- ============================================

-- Index on attendance_logs(user_id)
CREATE INDEX IF NOT EXISTS idx_attendance_logs_user_id 
ON attendance_logs(user_id);

-- Index on attendance_logs(time_utc desc)
CREATE INDEX IF NOT EXISTS idx_attendance_logs_time_utc_desc 
ON attendance_logs(time_utc DESC);

-- Index on attendance_logs(is_mock_location)
CREATE INDEX IF NOT EXISTS idx_attendance_logs_is_mock_location 
ON attendance_logs(is_mock_location);

-- Index on attendance_logs(is_offline)
CREATE INDEX IF NOT EXISTS idx_attendance_logs_is_offline 
ON attendance_logs(is_offline);

-- Index on attendance_profiles(role)
CREATE INDEX IF NOT EXISTS idx_attendance_profiles_role 
ON attendance_profiles(role);

-- ============================================
-- SEED DATA
-- ============================================

-- Insert one site: University Campus
INSERT INTO attendance_sites (name, lat, lng, radius_m)
VALUES ('University Campus', 22.5726, 88.3639, 200)
ON CONFLICT (name) DO NOTHING;

-- ============================================
-- END OF SCRIPT
-- ============================================

