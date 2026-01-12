-- Add is_active column to attendance_profiles table
-- This migration adds the is_active boolean column with a default value of true

ALTER TABLE attendance_profiles 
ADD COLUMN IF NOT EXISTS is_active boolean DEFAULT true;

-- Update existing records to be active by default
UPDATE attendance_profiles 
SET is_active = true 
WHERE is_active IS NULL;

-- Add comment to column
COMMENT ON COLUMN attendance_profiles.is_active IS 'Whether the user profile is active';

