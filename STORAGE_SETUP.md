# Supabase Storage Bucket Setup Guide

## Bucket: `attendance-proofs`

### Manual Setup Steps (Recommended)

#### Step 1: Create Bucket via Dashboard

1. Go to your Supabase project dashboard
2. Navigate to **Storage** in the left sidebar
3. Click **New Bucket**
4. Configure:
   - **Name**: `attendance-proofs`
   - **Public bucket**: `false` (unchecked - we use RLS)
   - **File size limit**: `5 MB` (or adjust as needed)
   - **Allowed MIME types**: `image/jpeg, image/jpg, image/png`
5. Click **Create bucket**

#### Step 2: Run SQL Policies

1. Go to **SQL Editor** in Supabase dashboard
2. Copy and paste the contents of `dbscript/storage_bucket.sql`
3. Click **Run** to execute

#### Step 3: Verify Setup

Run these queries in SQL Editor to verify:

```sql
-- Check bucket exists
SELECT * FROM storage.buckets WHERE id = 'attendance-proofs';

-- Check policies exist
SELECT policyname, cmd, qual, with_check 
FROM pg_policies 
WHERE tablename = 'objects' 
AND policyname LIKE '%attendance-proofs%';
```

### Storage Policies Summary

| Policy | Action | Who | Access |
|--------|--------|-----|--------|
| Users can upload to own folder | INSERT | authenticated | `/{user_id}/*` |
| Users can read own files | SELECT | authenticated | `/{user_id}/*` |
| Admins can read all files | SELECT | authenticated | All files |
| Users can update own files | UPDATE | authenticated | `/{user_id}/*` |
| Users can delete own files | DELETE | authenticated | `/{user_id}/*` |

### Folder Structure

Files must be uploaded with path format:
```
{user_id}/{filename}
```

**Example:**
```
550e8400-e29b-41d4-a716-446655440000/selfie_1234567890.jpg
```

### Code Usage

#### Upload File (Flutter)

```dart
final userId = appState.userId!;
final fileName = 'selfie_${DateTime.now().millisecondsSinceEpoch}.jpg';
final filePath = '$userId/$fileName';

await supabase.storage
  .from('attendance-proofs')
  .upload(filePath, fileBytes);
```

#### Get Public URL

```dart
final url = supabase.storage
  .from('attendance-proofs')
  .getPublicUrl('$userId/$fileName');
```

### Troubleshooting

#### Issue: "new row violates row-level security policy"
- **Solution**: Ensure you're uploading to `{user_id}/` folder
- Verify user is authenticated
- Check bucket name is exactly `attendance-proofs`

#### Issue: "bucket not found"
- **Solution**: Create bucket via dashboard first
- Verify bucket ID is exactly `attendance-proofs`

#### Issue: Admin cannot read files
- **Solution**: Verify admin role in `attendance_profiles` table
- Check `attendance_is_admin()` function exists

### Security Notes

- ✅ RLS enabled on storage.objects
- ✅ Users can only access their own folder
- ✅ Admins can read all files (for review)
- ✅ Files are not publicly accessible
- ✅ Folder structure enforces user isolation

