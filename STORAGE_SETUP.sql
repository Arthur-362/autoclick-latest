-- =====================================================
-- Настройка Supabase Storage для фото товаров
-- Supabase → SQL Editor → New query → Run
-- =====================================================

-- Удаляем старый bucket если был (пересоздаём с правильными типами)
DELETE FROM storage.objects WHERE bucket_id = 'product-images';
DELETE FROM storage.buckets WHERE id = 'product-images';

-- Создаём публичный bucket
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'product-images',
  'product-images',
  true,
  5242880,
  ARRAY['image/jpeg', 'image/jpg', 'image/png', 'image/webp', 'image/gif']
);

-- Политики доступа (пересоздаём)
DROP POLICY IF EXISTS "allow_upload" ON storage.objects;
DROP POLICY IF EXISTS "allow_select" ON storage.objects;
DROP POLICY IF EXISTS "allow_delete" ON storage.objects;

CREATE POLICY "allow_upload" ON storage.objects
  FOR INSERT TO anon, authenticated
  WITH CHECK (bucket_id = 'product-images');

CREATE POLICY "allow_select" ON storage.objects
  FOR SELECT TO anon, authenticated
  USING (bucket_id = 'product-images');

CREATE POLICY "allow_delete" ON storage.objects
  FOR DELETE TO anon, authenticated
  USING (bucket_id = 'product-images');
