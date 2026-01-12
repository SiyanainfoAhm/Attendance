-- ============================================
-- ATTENDANCE TRACKING TABLE
-- ============================================
-- This table stores periodic tracking updates (every 5 minutes)
-- to calculate productive hours and track location during work hours

CREATE TABLE IF NOT EXISTS attendance_tracking (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    clock_in_time_utc timestamptz NOT NULL,
    tracking_time_utc timestamptz NOT NULL,
    hours_worked_seconds integer NOT NULL,
    productive_hours_seconds integer DEFAULT 0,
    lat double precision,
    lng double precision,
    accuracy_m double precision,
    geo_status text CHECK (geo_status IN ('inside', 'outside')),
    is_offline boolean DEFAULT false,
    created_at timestamptz DEFAULT now()
);

-- Index for efficient queries
CREATE INDEX IF NOT EXISTS idx_attendance_tracking_user_id 
ON attendance_tracking(user_id);

CREATE INDEX IF NOT EXISTS idx_attendance_tracking_clock_in 
ON attendance_tracking(user_id, clock_in_time_utc);

CREATE INDEX IF NOT EXISTS idx_attendance_tracking_time 
ON attendance_tracking(tracking_time_utc DESC);

-- ============================================
-- RLS POLICIES FOR attendance_tracking
-- ============================================

ALTER TABLE attendance_tracking ENABLE ROW LEVEL SECURITY;

-- Users can insert their own tracking data
CREATE POLICY "Users can insert their own tracking data"
ON attendance_tracking
FOR INSERT
TO authenticated
WITH CHECK (auth.uid() = user_id);

-- Users can read their own tracking data
CREATE POLICY "Users can read their own tracking data"
ON attendance_tracking
FOR SELECT
TO authenticated
USING (auth.uid() = user_id);

-- Admins can read all tracking data
CREATE POLICY "Admins can read all tracking data"
ON attendance_tracking
FOR SELECT
TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM attendance_profiles
        WHERE attendance_profiles.user_id = auth.uid()
        AND attendance_profiles.role = 'admin'
    )
);

