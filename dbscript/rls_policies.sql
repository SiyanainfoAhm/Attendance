-- ============================================
-- Attendance Demo App - Row Level Security (RLS)
-- Supabase/PostgreSQL
-- ============================================

-- ============================================
-- ENABLE RLS ON ALL TABLES
-- ============================================

ALTER TABLE attendance_sites ENABLE ROW LEVEL SECURITY;
ALTER TABLE attendance_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE attendance_face_enrollments ENABLE ROW LEVEL SECURITY;
ALTER TABLE attendance_logs ENABLE ROW LEVEL SECURITY;

-- ============================================
-- HELPER FUNCTION: attendance_is_admin()
-- ============================================

CREATE OR REPLACE FUNCTION attendance_is_admin()
RETURNS boolean
LANGUAGE sql
SECURITY DEFINER
STABLE
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM attendance_profiles
        WHERE user_id = auth.uid()
        AND role = 'admin'
    );
$$;

-- ============================================
-- POLICIES: attendance_profiles
-- ============================================

-- User can insert own profile (needed after signup)
CREATE POLICY "Users can insert own profile"
ON attendance_profiles
FOR INSERT
TO authenticated
WITH CHECK (user_id = auth.uid());

-- User can read own row
CREATE POLICY "Users can read own profile"
ON attendance_profiles
FOR SELECT
TO authenticated
USING (user_id = auth.uid());

-- User can update own row
CREATE POLICY "Users can update own profile"
ON attendance_profiles
FOR UPDATE
TO authenticated
USING (user_id = auth.uid())
WITH CHECK (user_id = auth.uid());

-- Admin can read all profiles
CREATE POLICY "Admins can read all profiles"
ON attendance_profiles
FOR SELECT
TO authenticated
USING (attendance_is_admin());

-- ============================================
-- POLICIES: attendance_sites
-- ============================================

-- Authenticated users can read all sites
CREATE POLICY "Authenticated users can read sites"
ON attendance_sites
FOR SELECT
TO authenticated
USING (true);

-- ============================================
-- POLICIES: attendance_face_enrollments
-- ============================================

-- User can read own enrollments
CREATE POLICY "Users can read own enrollments"
ON attendance_face_enrollments
FOR SELECT
TO authenticated
USING (user_id = auth.uid());

-- User can insert own enrollments
CREATE POLICY "Users can insert own enrollments"
ON attendance_face_enrollments
FOR INSERT
TO authenticated
WITH CHECK (user_id = auth.uid());

-- User can update own enrollments
CREATE POLICY "Users can update own enrollments"
ON attendance_face_enrollments
FOR UPDATE
TO authenticated
USING (user_id = auth.uid())
WITH CHECK (user_id = auth.uid());

-- User can delete own enrollments
CREATE POLICY "Users can delete own enrollments"
ON attendance_face_enrollments
FOR DELETE
TO authenticated
USING (user_id = auth.uid());

-- Admin can read all enrollments
CREATE POLICY "Admins can read all enrollments"
ON attendance_face_enrollments
FOR SELECT
TO authenticated
USING (attendance_is_admin());

-- ============================================
-- POLICIES: attendance_logs
-- ============================================

-- User can insert only own logs
CREATE POLICY "Users can insert own logs"
ON attendance_logs
FOR INSERT
TO authenticated
WITH CHECK (user_id = auth.uid());

-- User can read only own logs
CREATE POLICY "Users can read own logs"
ON attendance_logs
FOR SELECT
TO authenticated
USING (user_id = auth.uid());

-- Admin can read all logs
CREATE POLICY "Admins can read all logs"
ON attendance_logs
FOR SELECT
TO authenticated
USING (attendance_is_admin());

-- ============================================
-- END OF SCRIPT
-- ============================================

