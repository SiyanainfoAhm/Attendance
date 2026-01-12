-- ============================================
-- Supabase Storage Bucket Configuration
-- Bucket: attendance-proofs
-- ============================================

-- ============================================
-- STEP 1: Create Storage Bucket
-- ============================================

-- Create the bucket (if it doesn't exist)
-- Note: This must be done via Supabase Dashboard or API
-- Go to: Storage > New Bucket
-- Name: attendance-proofs
-- Public: false (we'll use RLS policies)
-- File size limit: 5MB (adjust as needed)
-- Allowed MIME types: image/jpeg, image/jpg, image/png

-- OR use SQL (if bucket doesn't exist):
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'attendance-proofs',
  'attendance-proofs',
  false,
  5242880, -- 5MB in bytes
  ARRAY['image/jpeg', 'image/jpg', 'image/png']
)
ON CONFLICT (id) DO NOTHING;

-- ============================================
-- STEP 2: Enable RLS on Storage Objects
-- ============================================

-- RLS is enabled by default on storage.objects
-- Verify with:
-- SELECT * FROM pg_policies WHERE tablename = 'objects';

-- ============================================
-- STEP 3: Storage Policies
-- ============================================

-- Policy 1: Users can upload files to their own folder
CREATE POLICY "Users can upload to own folder"
ON storage.objects
FOR INSERT
TO authenticated
WITH CHECK (
  bucket_id = 'attendance-proofs'
  AND (storage.foldername(name))[1] = auth.uid()::text
);

-- Policy 2: Users can read files from their own folder
CREATE POLICY "Users can read own files"
ON storage.objects
FOR SELECT
TO authenticated
USING (
  bucket_id = 'attendance-proofs'
  AND (storage.foldername(name))[1] = auth.uid()::text
);

-- Policy 3: Admins can read all files
CREATE POLICY "Admins can read all files"
ON storage.objects
FOR SELECT
TO authenticated
USING (
  bucket_id = 'attendance-proofs'
  AND EXISTS (
    SELECT 1
    FROM attendance_profiles
    WHERE user_id = auth.uid()
    AND role = 'admin'
  )
);

-- Policy 4: Users can update files in their own folder
CREATE POLICY "Users can update own files"
ON storage.objects
FOR UPDATE
TO authenticated
USING (
  bucket_id = 'attendance-proofs'
  AND (storage.foldername(name))[1] = auth.uid()::text
)
WITH CHECK (
  bucket_id = 'attendance-proofs'
  AND (storage.foldername(name))[1] = auth.uid()::text
);

-- Policy 5: Users can delete files from their own folder
CREATE POLICY "Users can delete own files"
ON storage.objects
FOR DELETE
TO authenticated
USING (
  bucket_id = 'attendance-proofs'
  AND (storage.foldername(name))[1] = auth.uid()::text
);

-- ============================================
-- STEP 4: Helper Function (Optional)
-- ============================================

-- Helper function to check if user is admin
-- (Reuses existing attendance_is_admin function)
-- If not exists, create it:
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
-- VERIFICATION QUERIES
-- ============================================

-- Check bucket exists:
-- SELECT * FROM storage.buckets WHERE id = 'attendance-proofs';

-- Check policies exist:
-- SELECT * FROM pg_policies 
-- WHERE tablename = 'objects' 
-- AND policyname LIKE '%attendance-proofs%';

-- ============================================
-- USAGE NOTES
-- ============================================

-- When uploading files, use path format:
-- {user_id}/{filename}
-- Example: "550e8400-e29b-41d4-a716-446655440000/selfie_1234567890.jpg"

-- The storage.foldername(name) function extracts folder path
-- [1] gets the first folder (user_id)

-- ============================================
-- END OF SCRIPT
-- ============================================

