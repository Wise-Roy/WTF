-- Run this in Supabase SQL Editor (Dashboard > SQL Editor > New Query)

-- Users table
CREATE TABLE IF NOT EXISTS users (
  id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
  email text NOT NULL UNIQUE,
  created_at timestamptz DEFAULT now()
);

-- Magic link tokens
CREATE TABLE IF NOT EXISTS magic_link_tokens (
  id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
  email text NOT NULL,
  token text NOT NULL UNIQUE,
  expires_at timestamptz NOT NULL,
  used boolean DEFAULT false,
  created_at timestamptz DEFAULT now()
);

-- Profiles
CREATE TABLE IF NOT EXISTS profiles (
  id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id uuid REFERENCES users(id) ON DELETE CASCADE UNIQUE,
  name text DEFAULT '',
  phone text DEFAULT '',
  address_line1 text DEFAULT '',
  city text DEFAULT '',
  zip text DEFAULT '',
  country text DEFAULT 'IN',
  updated_at timestamptz DEFAULT now()
);

-- Orders
CREATE TABLE IF NOT EXISTS orders (
  id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id uuid REFERENCES users(id) ON DELETE CASCADE,
  order_number text NOT NULL,
  status text DEFAULT 'pending',
  total numeric(10,2) NOT NULL,
  items jsonb DEFAULT '[]',
  created_at timestamptz DEFAULT now()
);

-- Support queries
CREATE TABLE IF NOT EXISTS support_queries (
  id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id uuid REFERENCES users(id) ON DELETE CASCADE,
  subject text NOT NULL,
  related_order_id uuid REFERENCES orders(id),
  message text NOT NULL,
  status text DEFAULT 'open',
  created_at timestamptz DEFAULT now()
);

-- Enable RLS but allow all for now (dev mode)
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE magic_link_tokens ENABLE ROW LEVEL SECURITY;
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE support_queries ENABLE ROW LEVEL SECURITY;

-- Permissive policies for dev
CREATE POLICY "Allow all on users" ON users FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Allow all on magic_link_tokens" ON magic_link_tokens FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Allow all on profiles" ON profiles FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Allow all on orders" ON orders FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Allow all on support_queries" ON support_queries FOR ALL USING (true) WITH CHECK (true);

-- Products table
CREATE TABLE IF NOT EXISTS products (
  id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
  image jsonb NOT NULL DEFAULT '[]',
  prod_name text NOT NULL,
  prod_price numeric(10,2) NOT NULL CHECK (prod_price > 0),
  prod_quantity integer NOT NULL DEFAULT 0 CHECK (prod_quantity >= 0),
  prod_description text NOT NULL,
  prod_label text NOT NULL DEFAULT 'New',
  prod_rank integer NOT NULL DEFAULT 0,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- Unique rank for non-zero ranked products
CREATE UNIQUE INDEX IF NOT EXISTS products_unique_rank
  ON products (prod_rank) WHERE prod_rank > 0;

-- Performance indexes
CREATE INDEX IF NOT EXISTS idx_products_created_at ON products (created_at DESC);
CREATE INDEX IF NOT EXISTS idx_products_label ON products (prod_label);
CREATE INDEX IF NOT EXISTS idx_products_rank ON products (prod_rank ASC) WHERE prod_rank > 0;

ALTER TABLE products ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Allow all on products" ON products FOR ALL USING (true) WITH CHECK (true);

-- Function to shift ranks when inserting/updating to avoid conflicts
CREATE OR REPLACE FUNCTION shift_product_ranks(target_rank integer, exclude_id uuid DEFAULT NULL)
RETURNS void AS $$
BEGIN
  UPDATE products
  SET prod_rank = prod_rank + 1, updated_at = now()
  WHERE prod_rank >= target_rank
    AND prod_rank > 0
    AND (exclude_id IS NULL OR id != exclude_id);
END;
$$ LANGUAGE plpgsql;

-- About sections (max 3, admin-controlled)
CREATE TABLE IF NOT EXISTS about_sections (
  id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
  position integer NOT NULL CHECK (position >= 1 AND position <= 3) UNIQUE,
  tagline text NOT NULL DEFAULT 'Our Story',
  heading text NOT NULL DEFAULT '',
  body text NOT NULL DEFAULT '',
  images jsonb NOT NULL DEFAULT '[]',
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE about_sections ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Allow all on about_sections" ON about_sections FOR ALL USING (true) WITH CHECK (true);

-- Hero settings (single row for hero video + designer hero images)
CREATE TABLE IF NOT EXISTS hero_settings (
  id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
  video_url text NOT NULL DEFAULT '/into.mp4',
  designer_photo_1 text NOT NULL DEFAULT '',
  designer_photo_2 text NOT NULL DEFAULT '',
  designer_photo_3 text NOT NULL DEFAULT '',
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE hero_settings ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Allow all on hero_settings" ON hero_settings FOR ALL USING (true) WITH CHECK (true);

-- Seed default hero row
INSERT INTO hero_settings (video_url) VALUES ('/into.mp4') ON CONFLICT DO NOTHING;

-- Musicians table
CREATE TABLE IF NOT EXISTS musicians (
  id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
  name text NOT NULL,
  photo text NOT NULL DEFAULT '',
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_musicians_created_at ON musicians (created_at DESC);

ALTER TABLE musicians ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Allow all on musicians" ON musicians FOR ALL USING (true) WITH CHECK (true);

-- ══════════════════════════════════════════════════════════════
-- USER MANAGEMENT ADDITIONS
-- ══════════════════════════════════════════════════════════════

-- Add password_hash and is_restricted to users table
ALTER TABLE users ADD COLUMN IF NOT EXISTS password_hash text;
ALTER TABLE users ADD COLUMN IF NOT EXISTS is_restricted boolean DEFAULT false;
ALTER TABLE users ADD COLUMN IF NOT EXISTS full_name text DEFAULT '';

-- Expand profiles with more address fields
ALTER TABLE profiles ADD COLUMN IF NOT EXISTS house_flat text DEFAULT '';
ALTER TABLE profiles ADD COLUMN IF NOT EXISTS street text DEFAULT '';
ALTER TABLE profiles ADD COLUMN IF NOT EXISTS state text DEFAULT '';

-- Add token_type to magic_link_tokens for password reset support
ALTER TABLE magic_link_tokens ADD COLUMN IF NOT EXISTS token_type text DEFAULT 'magic_link';

-- Wishlist table
CREATE TABLE IF NOT EXISTS wishlist (
  id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id uuid REFERENCES users(id) ON DELETE CASCADE NOT NULL,
  product_id uuid REFERENCES products(id) ON DELETE CASCADE NOT NULL,
  created_at timestamptz DEFAULT now(),
  UNIQUE(user_id, product_id)
);

CREATE INDEX IF NOT EXISTS idx_wishlist_user ON wishlist (user_id);
CREATE INDEX IF NOT EXISTS idx_wishlist_product ON wishlist (product_id);

ALTER TABLE wishlist ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Allow all on wishlist" ON wishlist FOR ALL USING (true) WITH CHECK (true);

-- Feedback table
CREATE TABLE IF NOT EXISTS feedback (
  id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id uuid REFERENCES users(id) ON DELETE CASCADE NOT NULL,
  message text NOT NULL,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_feedback_user ON feedback (user_id);

ALTER TABLE feedback ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Allow all on feedback" ON feedback FOR ALL USING (true) WITH CHECK (true);

-- Product fabric / fit / care (optional per-product specs)
ALTER TABLE products ADD COLUMN IF NOT EXISTS prod_fabric text DEFAULT '';
ALTER TABLE products ADD COLUMN IF NOT EXISTS prod_fit text DEFAULT '';
ALTER TABLE products ADD COLUMN IF NOT EXISTS prod_care text DEFAULT '';

-- Chapter descriptions for product page (3 chapters, one per image)
ALTER TABLE products ADD COLUMN IF NOT EXISTS prod_chapter_1 text DEFAULT '';
ALTER TABLE products ADD COLUMN IF NOT EXISTS prod_chapter_2 text DEFAULT '';
ALTER TABLE products ADD COLUMN IF NOT EXISTS prod_chapter_3 text DEFAULT '';

-- Design page images (3 images stored as jsonb array in hero_settings)
ALTER TABLE hero_settings ADD COLUMN IF NOT EXISTS design_images jsonb NOT NULL DEFAULT '["","",""]';

-- Collection hero images (3 images for collections page parallax hero)
ALTER TABLE hero_settings ADD COLUMN IF NOT EXISTS collection_hero_1 text NOT NULL DEFAULT '';
ALTER TABLE hero_settings ADD COLUMN IF NOT EXISTS collection_hero_2 text NOT NULL DEFAULT '';
ALTER TABLE hero_settings ADD COLUMN IF NOT EXISTS collection_hero_3 text NOT NULL DEFAULT '';

-- Storage bucket for collection hero images
INSERT INTO storage.buckets (id, name, public) VALUES ('collections', 'collections', true) ON CONFLICT DO NOTHING;
CREATE POLICY "Public read collections" ON storage.objects FOR SELECT USING (bucket_id = 'collections');
CREATE POLICY "Admin insert collections" ON storage.objects FOR INSERT WITH CHECK (bucket_id = 'collections');
CREATE POLICY "Admin update collections" ON storage.objects FOR UPDATE USING (bucket_id = 'collections');
CREATE POLICY "Admin delete collections" ON storage.objects FOR DELETE USING (bucket_id = 'collections');

-- Optional short bio shown under the musician's name on the musician page
ALTER TABLE musicians ADD COLUMN IF NOT EXISTS description text NOT NULL DEFAULT '';

-- Footer legal PDFs (Company column: Terms of Service, Shipping Policy, Return & Privacy Policy)
ALTER TABLE footer_settings ADD COLUMN IF NOT EXISTS terms_of_service_pdf text NOT NULL DEFAULT '';
ALTER TABLE footer_settings ADD COLUMN IF NOT EXISTS shipping_policy_pdf text NOT NULL DEFAULT '';

-- Storage bucket for policy PDFs
INSERT INTO storage.buckets (id, name, public) VALUES ('documents', 'documents', true) ON CONFLICT DO NOTHING;
CREATE POLICY "Public read documents" ON storage.objects FOR SELECT USING (bucket_id = 'documents');
CREATE POLICY "Admin insert documents" ON storage.objects FOR INSERT WITH CHECK (bucket_id = 'documents');
CREATE POLICY "Admin update documents" ON storage.objects FOR UPDATE USING (bucket_id = 'documents');
CREATE POLICY "Admin delete documents" ON storage.objects FOR DELETE USING (bucket_id = 'documents');

-- Quick Info bullets shown on the product story page (3 short points, optional)
ALTER TABLE products ADD COLUMN IF NOT EXISTS prod_quick_info_1 text NOT NULL DEFAULT '';
ALTER TABLE products ADD COLUMN IF NOT EXISTS prod_quick_info_2 text NOT NULL DEFAULT '';
ALTER TABLE products ADD COLUMN IF NOT EXISTS prod_quick_info_3 text NOT NULL DEFAULT '';

-- Press page images (10 images stored as jsonb array in hero_settings)
ALTER TABLE hero_settings ADD COLUMN IF NOT EXISTS press_images jsonb NOT NULL DEFAULT '["","","","","","","","","",""]';
ALTER TABLE hero_settings ADD COLUMN IF NOT EXISTS press_description text NOT NULL DEFAULT '';

-- Storage bucket for design/press images
INSERT INTO storage.buckets (id, name, public) VALUES ('designs', 'designs', true) ON CONFLICT DO NOTHING;
CREATE POLICY "Public read designs" ON storage.objects FOR SELECT USING (bucket_id = 'designs');
CREATE POLICY "Admin insert designs" ON storage.objects FOR INSERT WITH CHECK (bucket_id = 'designs');
CREATE POLICY "Admin update designs" ON storage.objects FOR UPDATE USING (bucket_id = 'designs');
CREATE POLICY "Admin delete designs" ON storage.objects FOR DELETE USING (bucket_id = 'designs');

-- Work page PDFs (3 entries of {title, url} stored as jsonb array in footer_settings)
ALTER TABLE footer_settings ADD COLUMN IF NOT EXISTS work_pdfs jsonb NOT NULL DEFAULT '[{"title":"","url":""},{"title":"","url":""},{"title":"","url":""}]';

-- Available sizes per product, as labels from the sizing chart (XS .. 4XL)
ALTER TABLE products ADD COLUMN IF NOT EXISTS prod_sizes jsonb NOT NULL DEFAULT '[]';

-- "Featured In" press logos (12 slots stored as jsonb array in hero_settings)
ALTER TABLE hero_settings ADD COLUMN IF NOT EXISTS featured_images jsonb NOT NULL DEFAULT '["","","","","","","","","","","",""]';
