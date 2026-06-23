# АвтоКлик (AutoClick)

Мобильное приложение на Flutter/Dart для подбора и заказа шин, дисков и автозапчастей.
Каталог, заказы и админ-панель работают на **Supabase** (PostgreSQL + Realtime) —
изменения видны всем пользователям в реальном времени, без перезапуска приложения.

## ⚠️ Перед первым запуском — нужно подключить Supabase

Без этого шага приложение запустится, но все экраны покажут ошибку подключения
к базе (это контролируемая ошибка, не баг — см. `lib/main.dart`).

### Шаг 1. Создать проект Supabase
1. Зайди на https://supabase.com/dashboard → **New project**.
2. Придумай имя, пароль базы данных (сохрани его, пригодится позже) и регион.
3. Подожди 1–2 минуты, пока проект поднимется.

### Шаг 2. Создать таблицы
Открой **SQL Editor** в боковом меню проекта → **New query** → вставь и выполни:

```sql
-- категории каталога
create table if not exists categories (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  parent_id uuid references categories(id) on delete cascade,
  kind text not null,
  icon text not null default '📦'
);

-- товары
create table if not exists products (
  id uuid primary key default gen_random_uuid(),
  category_id uuid not null references categories(id) on delete cascade,
  name text not null,
  brand text not null,
  price numeric not null,
  description text not null default '',
  image_url text,
  car_brand text,
  width int,
  profile int,
  diameter int,
  in_stock boolean not null default true
);

-- заказы
create table if not exists orders (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null,
  product_name text not null,
  price numeric not null,
  customer_name text not null,
  phone text not null,
  delivery_type text not null,
  address text,
  created_at timestamptz not null default now()
);

-- открываем доступ анонимному ключу (учебный проект — без авторизации пользователей).
-- Row Level Security не включаем, поэтому действуют только эти GRANT.
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on categories, products, orders to anon, authenticated;

-- включаем Realtime для всех трёх таблиц
alter publication supabase_realtime add table categories;
alter publication supabase_realtime add table products;
alter publication supabase_realtime add table orders;
```

### Шаг 3. Взять URL и ключ проекта
1. **Project Settings** (значок шестерёнки) → **API Keys**.
2. На вкладке **"Publishable and secret API keys"**:
   - **Publishable key** → нажми на иконку копирования рядом с `default`,
     скопируется полный ключ вида `sb_publishable_...`. Используем именно его.
   - **Secret key** — НЕ используем в приложении, это ключ для сервера/бэкенда.
3. **Project URL** возьми в **Project Settings → Data API** (вверху страницы) —
   выглядит как `https://xxxxxxxx.supabase.co`.

### Шаг 4. Вставить их в проект
Открой `lib/supabase_config.dart` и замени плейсхолдеры:

```dart
const String supabaseUrl = 'https://xxxxxxxx.supabase.co';
const String supabaseAnonKey = 'sb_publishable_...'; // полный ключ, не обрезанный
```

### Шаг 5. Запустить
Открой проект в Android Studio (см. ниже) и нажми Run. При первом запуске
приложение само заполнит каталог демо-данными (см. `seedIfEmpty()` в
`lib/db/catalog_service.dart`). Зайди в Supabase → **Table Editor**,
чтобы увидеть созданные строки.

## Как открыть и запустить в Android Studio

1. Распакуй архив.
2. **File → Open...** → выбери папку проекта (`autoclick`).
3. Подожди **Pub get** (подтянутся зависимости, включая supabase_flutter).
4. Подключи телефон или запусти эмулятор → **Run** (▶).

Если Android Studio не видит Flutter-плагин — установи его через
**File → Settings → Plugins → Flutter**.

## Где что лежит

```
lib/
  main.dart                  — Supabase.initialize(), сидинг, онбординг
  supabase_config.dart       — сюда вставляешь свой URL и anon-ключ
  models/
    category.dart            — ProductCategory (таблица categories)
    product.dart              — Product (таблица products)
    order.dart                — CustomerOrder (таблица orders)
  db/
    catalog_service.dart     — все запросы и realtime-стримы к Supabase
  theme/app_theme.dart       — цветовая палитра и стили из ТЗ
  widgets/
    placeholder_image.dart   — система заглушек "Фото недоступно"
    success_checkmark.dart   — анимация успеха (без Lottie/ассетов)
    buy_bottom_sheet.dart    — оформление заказа в 2–3 клика
    filter_bottom_sheet.dart — адаптивные фильтры (шины / диски / запчасти)
    product_card.dart        — карточка товара
  screens/
    onboarding_screen.dart   — приветственные слайды + "Пропустить"
    home_screen.dart         — поиск, категории (StreamBuilder)
    category_screen.dart     — подкатегории + товары + фильтры (StreamBuilder)
    garage_screen.dart       — выбор марки авто ("Гараж")
    admin_screen.dart        — админ-панель (категории/товары)
    admin_category_form.dart
    admin_product_form.dart
```

## Почему модель называется `ProductCategory`, а не `Category`

Имя `Category` уже занято служебным классом из `package:flutter/foundation.dart`
(используется внутри самого Flutter SDK для аннотаций виджетов). Если в одном
файле одновременно импортировать `flutter/material.dart` и свою модель с тем же
именем — получится ошибка компиляции `imported from both ...`. Поэтому модель
категории каталога называется `ProductCategory`.

## Почему именно так устроены realtime-запросы

`.stream()` в supabase_flutter не умеет фильтровать "колонка IS NULL"
(только `.eq`, `.neq`, `.gt`, `.lt`, `.inFilter`). Поэтому категории верхнего
уровня и подкатегории получаются из одного общего потока всех категорий
(`watchAllCategories()`) с фильтром на стороне Flutter — для каталога такого
размера это быстрее и проще, чем городить отдельные запросы.

## Админ-панель

Доступна по иконке 🔧 в шапке главного экрана. PIN-код по умолчанию: **1234**
(меняется в `lib/screens/home_screen.dart`, метод `_openAdmin`).
Добавленные категории/товары появляются у всех пользователей мгновенно —
это и есть тот самый realtime-синк из ТЗ, по-настоящему через сеть.

## Если что-то не работает

- **Экран показывает "Не удалось подключиться к Supabase"** — проверь
  `lib/supabase_config.dart` (правильные ли URL/ключ) и что таблицы созданы
  (Шаг 2 выше).
- **Изменения в админ-панели не появляются на других телефонах** — убедись,
  что выполнил последние три строки SQL-скрипта (`alter publication
  supabase_realtime add table ...`) — без них realtime не работает, хотя
  обычные запросы (чтение/запись) работают нормально.
- Убедись, что выбран JDK 17 (**Settings → Build Tools → Gradle**).
- `flutter pub get` в корне проекта, если Android Studio сам не подтянул зависимости.
