-- Main Character (Flagship Spotlight) shows an uploaded 16:9 video instead of a product image.
ALTER TABLE flagship_settings ADD COLUMN IF NOT EXISTS video_url text NOT NULL DEFAULT '';

-- Dedicated bucket so Supabase itself enforces the 30MB / video-only limit on signed uploads.
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types) VALUES
  ('flagship', 'flagship', true, 31457280, ARRAY['video/mp4', 'video/webm'])
ON CONFLICT (id) DO UPDATE SET
  public = EXCLUDED.public,
  file_size_limit = EXCLUDED.file_size_limit,
  allowed_mime_types = EXCLUDED.allowed_mime_types;

DROP POLICY IF EXISTS "Public read flagship" ON storage.objects;
DROP POLICY IF EXISTS "Admin write flagship" ON storage.objects;
CREATE POLICY "Public read flagship" ON storage.objects FOR SELECT USING (bucket_id = 'flagship');
CREATE POLICY "Admin write flagship" ON storage.objects FOR ALL TO service_role
  USING (bucket_id = 'flagship') WITH CHECK (bucket_id = 'flagship');
