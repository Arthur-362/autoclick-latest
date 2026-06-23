-- =====================================================
-- МИГРАЦИЯ: добавить новые поля в существующую БД
-- Запусти в Supabase → SQL Editor → New query
-- =====================================================

-- 1. Остаток на складе в таблице products
ALTER TABLE products
  ADD COLUMN IF NOT EXISTS stock_quantity int NOT NULL DEFAULT 0;

-- 2. Количество товара в заказе
ALTER TABLE orders
  ADD COLUMN IF NOT EXISTS quantity int NOT NULL DEFAULT 1;

-- 3. Статус заказа: 'new' | 'confirmed' | 'cancelled'
ALTER TABLE orders
  ADD COLUMN IF NOT EXISTS status text NOT NULL DEFAULT 'new';

-- 4. Категория товара в заказе (для отчёта по категориям)
ALTER TABLE orders
  ADD COLUMN IF NOT EXISTS product_category_id uuid;

-- 5. Права на новые колонки (уже включены в старый GRANT, но на всякий случай)
GRANT SELECT, INSERT, UPDATE, DELETE ON products, orders TO anon, authenticated;

-- =====================================================
-- Готово! Теперь можно запускать приложение.
-- Существующие товары получат stock_quantity = 0,
-- их можно поправить вручную в Table Editor:
--   Supabase → Table Editor → products → Edit
-- =====================================================
