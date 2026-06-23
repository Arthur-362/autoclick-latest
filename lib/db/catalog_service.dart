// ============================================================
// ФАЙЛ: lib/db/catalog_service.dart
// НАЗНАЧЕНИЕ: Единственный сервис для работы с Supabase.
//             Все запросы к БД идут только через этот файл.
//
// ПАТТЕРН: Singleton — один экземпляр на всё приложение.
//          Доступ: CatalogService.instance.методНазвание()
//
// РАЗДЕЛЫ:
//   CATEGORIES  — CRUD категорий каталога
//   PRODUCTS    — CRUD товаров + поиск
//   ORDERS      — создание заказов, подтверждение, отмена
//   АНАЛИТИКА   — выручка за день, по категориям, всего
//   СИДИНГ      — заполнение демо-данными при первом запуске
//
// REALTIME: методы watch*() возвращают Stream — данные
//           обновляются автоматически без перезагрузки экрана.
// ============================================================

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/category.dart';
import '../models/product.dart';
import '../models/order.dart';

class CatalogService {
  // Приватный конструктор — нельзя создать снаружи через CatalogService()
  CatalogService._internal();

  /// Единственный экземпляр сервиса (Singleton).
  static final CatalogService instance = CatalogService._internal();

  /// Клиент Supabase — через него идут все запросы к PostgreSQL
  final SupabaseClient _client = Supabase.instance.client;

  // ──────────────────────────────────────────────────────────
  // КАТЕГОРИИ
  // Таблица: categories (id, name, parent_id, kind, icon)
  // ──────────────────────────────────────────────────────────

  /// Подписка на ВСЕ категории (Realtime Stream).
  /// Обновляется автоматически при любом изменении в таблице.
  Stream<List<ProductCategory>> watchAllCategories() {
    return _client
        .from('categories')
        .stream(primaryKey: ['id'])
        .map((rows) => rows.map(ProductCategory.fromMap).toList());
  }

  /// Создать новую категорию (или подкатегорию, если задан parent_id).
  Future<void> addCategory(ProductCategory category) async {
    await _client.from('categories').insert(category.toMap());
  }

  /// Обновить поля существующей категории по ID.
  /// Передавай только те поля, которые нужно изменить:
  /// например {'name': 'Новое имя', 'icon': '🔥'}
  Future<void> updateCategory(String id, Map<String, dynamic> fields) async {
    await _client.from('categories').update(fields).eq('id', id);
  }

  /// Удалить категорию (и все товары внутри — CASCADE в БД).
  Future<void> deleteCategory(String id) async {
    await _client.from('categories').delete().eq('id', id);
  }

  // ──────────────────────────────────────────────────────────
  // ТОВАРЫ
  // Таблица: products (id, category_id, name, brand, price,
  //          description, image_url, car_brand, width, profile,
  //          diameter, in_stock, stock_quantity)
  // ──────────────────────────────────────────────────────────

  /// Подписка на товары ОДНОЙ подкатегории (Realtime Stream).
  /// Используется на экране CategoryScreen.
  Stream<List<Product>> watchProductsByCategory(String categoryId) {
    return _client
        .from('products')
        .stream(primaryKey: ['id'])
        .eq('category_id', categoryId)
        .map((rows) => rows.map(Product.fromMap).toList());
  }

  /// Подписка на ВСЕ товары (Realtime Stream).
  /// Используется в AdminScreen → вкладка «Товары».
  Stream<List<Product>> watchAllProducts() {
    return _client
        .from('products')
        .stream(primaryKey: ['id'])
        .map((rows) => rows.map(Product.fromMap).toList());
  }

  /// Полнотекстовый поиск товаров по названию И бренду (ilike = без учёта регистра).
  /// Результаты из обоих запросов мержатся и дедуплицируются по id.
  /// Используется в HomeScreen при вводе в строку поиска.
  Future<List<Product>> searchProducts(String query) async {
    final byName  = await _client.from('products').select().ilike('name', '%$query%');
    final byBrand = await _client.from('products').select().ilike('brand', '%$query%');

    // Мержим результаты, убираем дубликаты по id
    final merged = <String, Product>{};
    for (final row in [...byName, ...byBrand]) {
      final p = Product.fromMap(row as Map<String, dynamic>);
      if (p.id != null) merged[p.id!] = p;
    }
    return merged.values.toList();
  }

  /// Создать новый товар.
  Future<void> addProduct(Product product) async {
    await _client.from('products').insert(product.toMap());
  }

  /// Обновить товар полностью (все поля из модели Product).
  /// Используется при сохранении формы редактирования товара.
  Future<void> updateProductFull(String id, Product product) async {
    await _client.from('products').update(product.toMap()).eq('id', id);
  }

  /// Обновить только выбранные поля товара.
  /// Используется для быстрого изменения остатка прямо из списка:
  /// updateProduct(id, {'stock_quantity': 5, 'in_stock': true})
  Future<void> updateProduct(String id, Map<String, dynamic> fields) async {
    await _client.from('products').update(fields).eq('id', id);
  }

  /// Удалить товар по ID.
  Future<void> deleteProduct(String id) async {
    await _client.from('products').delete().eq('id', id);
  }

  // ──────────────────────────────────────────────────────────
  // ЗАКАЗЫ
  // Таблица: orders (id, product_id, product_name,
  //          product_category_id, price, quantity,
  //          customer_name, phone, delivery_type,
  //          address, created_at, status)
  // ──────────────────────────────────────────────────────────

  /// Создать новый заказ со статусом 'new'.
  /// Товар со склада НЕ списывается — только после подтверждения в админке.
  Future<void> placeOrder(CustomerOrder order) async {
    await _client.from('orders').insert(order.toMap());
  }

  /// Все заказы (для администратора).
  Stream<List<CustomerOrder>> watchOrders() {
    return _client
        .from('orders')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .map((rows) => rows.map(CustomerOrder.fromMap).toList());
  }

  /// Заказы конкретного пользователя (для клиентского кабинета).
  Stream<List<CustomerOrder>> watchMyOrders(String userId) {
    return _client
        .from('orders')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .map((rows) => rows.map(CustomerOrder.fromMap).toList());
  }

  /// Подтвердить заказ и списать товар со склада.
  ///
  /// Алгоритм:
  ///   1. Читаем текущий остаток товара
  ///   2. Если остатка меньше чем quantity → выбрасываем исключение (не списываем)
  ///   3. Обновляем stock_quantity и in_stock в таблице products
  ///   4. Меняем статус заказа на 'confirmed'
  ///
  /// Исключение ловится в _OrderCardState и показывается как SnackBar.
  Future<void> confirmOrder(CustomerOrder order) async {
    final productRow = await _client
        .from('products')
        .select('stock_quantity, in_stock')
        .eq('id', order.productId)
        .single();

    final currentQty = (productRow['stock_quantity'] as num?)?.toInt() ?? 0;
    if (currentQty < order.quantity) {
      throw Exception('Недостаточно товара на складе. Остаток: $currentQty шт.');
    }

    final newQty = currentQty - order.quantity;

    // Списываем со склада; если остаток = 0 — помечаем «нет в наличии»
    await _client.from('products').update({
      'stock_quantity': newQty,
      'in_stock': newQty > 0,
    }).eq('id', order.productId);

    await _client.from('orders').update({'status': 'confirmed'}).eq('id', order.id!);

    // Начисляем кешбек пользователю если он авторизован
    if (order.userId != null && order.cashbackEarned > 0) {
      try {
        // Импортируем AuthService лениво чтобы избежать циклических зависимостей
        final client = _client;
        final row = await client
            .from('user_profiles')
            .select('cashback_balance')
            .eq('id', order.userId!)
            .single();
        final current = (row['cashback_balance'] as num?)?.toDouble() ?? 0;
        final newBal = current - order.cashbackUsed + order.cashbackEarned;
        await client.from('user_profiles')
            .update({'cashback_balance': newBal < 0 ? 0.0 : newBal})
            .eq('id', order.userId!);
      } catch (_) {
        // Не критично — основной заказ уже подтверждён
      }
    }
  }

  /// Отменить заказ. Товар на склад НЕ возвращается — намеренно,
  /// чтобы не было проблем с двойным возвратом при повторной отмене.
  Future<void> cancelOrder(String orderId) async {
    await _client.from('orders').update({'status': 'cancelled'}).eq('id', orderId);
  }

  // ──────────────────────────────────────────────────────────
  // АНАЛИТИКА
  // Считаем только заказы со статусом 'confirmed'
  // ──────────────────────────────────────────────────────────

  /// Сумма всех подтверждённых заказов за сегодня (по local-времени устройства).
  Future<double> revenueToday() async {
    final today = DateTime.now();
    final from  = DateTime(today.year, today.month, today.day).toIso8601String();
    final to    = DateTime(today.year, today.month, today.day, 23, 59, 59).toIso8601String();

    final rows = await _client
        .from('orders')
        .select('price, quantity')
        .eq('status', 'confirmed')
        .gte('created_at', from)
        .lte('created_at', to);

    double total = 0;
    for (final r in rows as List) {
      final price = (r['price'] as num?)?.toDouble() ?? 0;
      final qty   = (r['quantity'] as num?)?.toInt() ?? 1;
      total += price * qty;
    }
    return total;
  }

  /// Выручка по категориям за всё время (только подтверждённые заказы).
  /// Возвращает Map: {'Шины': 45000.0, 'Масла': 12300.0, ...}
  /// Используется в _ReportsTab для построения баров.
  Future<Map<String, double>> revenueByCategory(List<ProductCategory> allCategories) async {
    final rows = await _client
        .from('orders')
        .select('price, quantity, product_category_id')
        .eq('status', 'confirmed');

    final Map<String, double> result = {};
    for (final r in rows as List) {
      final catId = r['product_category_id'] as String?;
      if (catId == null) continue;

      // Ищем название категории по ID; если не нашли — «Без категории»
      final catName = allCategories.firstWhere(
        (c) => c.id == catId,
        orElse: () => ProductCategory(id: catId, name: 'Без категории', kind: '', icon: '📦'),
      ).name;

      final price = (r['price'] as num?)?.toDouble() ?? 0;
      final qty   = (r['quantity'] as num?)?.toInt() ?? 1;
      result[catName] = (result[catName] ?? 0) + price * qty;
    }
    return result;
  }

  /// Общая выручка за всё время (только подтверждённые заказы).
  Future<double> revenueTotal() async {
    final rows = await _client
        .from('orders')
        .select('price, quantity')
        .eq('status', 'confirmed');

    double total = 0;
    for (final r in rows as List) {
      final price = (r['price'] as num?)?.toDouble() ?? 0;
      final qty   = (r['quantity'] as num?)?.toInt() ?? 1;
      total += price * qty;
    }
    return total;
  }

  // ──────────────────────────────────────────────────────────
  // ДЕМО-ДАННЫЕ (сидинг)
  // Вызывается один раз при первом запуске из main.dart → _prepare()
  // ──────────────────────────────────────────────────────────

  /// Заполняет базу демо-категориями и товарами, если она пустая.
  /// Если в таблице categories уже есть хотя бы одна запись — выходит сразу.
  Future<void> seedIfEmpty() async {
    final existing = await _client.from('categories').select('id').limit(1);
    if ((existing as List).isNotEmpty) return; // база уже заполнена

    // Вспомогательные функции для краткости
    Future<String> addCat(Map<String, dynamic> data) async {
      final row = await _client.from('categories').insert(data).select().single();
      return row['id'] as String;
    }
    Future<void> addProd(Map<String, dynamic> data) async {
      await _client.from('products').insert(data);
    }

    // Топ-уровень: Шины / Диски / Автозапчасти
    final tiresId = await addCat({'name': 'Шины',         'kind': 'tires', 'icon': '🛞'});
    final disksId = await addCat({'name': 'Диски',         'kind': 'disks', 'icon': '⚙️'});
    final partsId = await addCat({'name': 'Автозапчасти',  'kind': 'parts', 'icon': '🔧'});

    // Подкатегории шин
    final summer    = await addCat({'name': 'Летние',       'parent_id': tiresId, 'kind': 'tires', 'icon': '☀️'});
    final winter    = await addCat({'name': 'Зимние',       'parent_id': tiresId, 'kind': 'tires', 'icon': '❄️'});
    final allSeason = await addCat({'name': 'Всесезонные',  'parent_id': tiresId, 'kind': 'tires', 'icon': '🌦️'});

    // Подкатегории дисков
    final cast   = await addCat({'name': 'Литые',   'parent_id': disksId, 'kind': 'disks', 'icon': '⭕'});
    final forged = await addCat({'name': 'Кованые', 'parent_id': disksId, 'kind': 'disks', 'icon': '🔘'});
    final steel  = await addCat({'name': 'Стальные','parent_id': disksId, 'kind': 'disks', 'icon': '⚪'});

    // Подкатегории запчастей
    final oils      = await addCat({'name': 'Масла',             'parent_id': partsId, 'kind': 'parts', 'icon': '🛢️'});
    final batteries = await addCat({'name': 'Аккумуляторы',      'parent_id': partsId, 'kind': 'parts', 'icon': '🔋'});
    final brakes    = await addCat({'name': 'Тормозная система',  'parent_id': partsId, 'kind': 'parts', 'icon': '🛑'});

    // Летние шины
    await addProd(Product(categoryId: summer, name: 'Pilot Sport 4',   brand: 'Michelin',   price: 7800, width: 205, profile: 55, diameter: 16, stockQuantity: 10, description: 'Премиальная летняя шина с отличной управляемостью на сухой дороге.', imageUrl: 'https://images.unsplash.com/photo-1622185135505-2d795003994a?w=600').toMap());
    await addProd(Product(categoryId: summer, name: 'PremiumContact 6',brand: 'Continental',price: 8200, width: 215, profile: 60, diameter: 16, stockQuantity: 8,  description: 'Комфортная шина с коротким тормозным путём.', carBrand: 'Toyota', imageUrl: 'https://images.unsplash.com/photo-1605559424843-9e4c228bf1c2?w=600').toMap());
    await addProd(Product(categoryId: summer, name: 'Ecsta PS71',       brand: 'Kumho',      price: 5400, width: 195, profile: 65, diameter: 15, stockQuantity: 20, description: 'Бюджетная летняя шина для городской езды.').toMap());

    // Зимние шины
    await addProd(Product(categoryId: winter, name: 'X-Ice Snow',       brand: 'Michelin',   price: 9100, width: 205, profile: 55, diameter: 16, stockQuantity: 6,  description: 'Нешипуемая зимняя шина с отличным сцеплением на льду.', imageUrl: 'https://images.unsplash.com/photo-1577494259812-3596cfb3ea3d?w=600').toMap());
    await addProd(Product(categoryId: winter, name: 'Viking Contact 7', brand: 'Continental',price: 8700, width: 215, profile: 60, diameter: 16, stockQuantity: 4,  description: 'Скандинавская зимняя резина для сложных условий.', carBrand: 'Volkswagen').toMap());
    await addProd(Product(categoryId: winter, name: 'WinterCraft WP71', brand: 'Kumho',      price: 6200, width: 195, profile: 65, diameter: 15, stockQuantity: 15, description: 'Доступная зимняя шина с хорошими отзывами.').toMap());

    // Всесезонные шины
    await addProd(Product(categoryId: allSeason, name: 'CrossClimate 2',  brand: 'Michelin',   price: 8900, width: 205, profile: 55, diameter: 16, stockQuantity: 7, description: 'Универсальная шина для регионов с мягкими зимами.').toMap());
    await addProd(Product(categoryId: allSeason, name: 'WeatherContact',  brand: 'Continental',price: 8300, width: 215, profile: 60, diameter: 17, stockQuantity: 5, description: 'Всесезонная шина с маркировкой 3PMSF.', carBrand: 'Hyundai').toMap());

    // Диски
    await addProd(Product(categoryId: cast,   name: 'OZ Superturismo',    brand: 'OZ Racing', price: 12500, stockQuantity: 4,  description: 'Лёгкие литые диски R16 для спортивного стиля.', imageUrl: 'https://images.unsplash.com/photo-1568605117036-731ce9d8e0fb?w=600').toMap());
    await addProd(Product(categoryId: cast,   name: 'Replica BMW Style',  brand: 'Replica',   price: 9800,  stockQuantity: 6,  description: 'Реплика дисков BMW, R17.', carBrand: 'BMW').toMap());
    await addProd(Product(categoryId: forged, name: 'Vossen Forged HF',   brand: 'Vossen',    price: 38000, stockQuantity: 2,  description: 'Кованые диски премиум-класса, R18.').toMap());
    await addProd(Product(categoryId: steel,  name: 'Стальной диск 15"',  brand: 'СтальДиск', price: 3200,  stockQuantity: 25, description: 'Надёжный бюджетный диск для зимнего комплекта.').toMap());

    // Масла
    await addProd(Product(categoryId: oils, name: 'Edge 5W-30', brand: 'Castrol', price: 3400, stockQuantity: 30, description: 'Синтетическое моторное масло, 4 литра.', imageUrl: 'https://images.unsplash.com/photo-1632823469850-1b7b1e8b7e7c?w=600').toMap());
    await addProd(Product(categoryId: oils, name: 'Ultra 5W-40',brand: 'Mobil',   price: 3100, stockQuantity: 18, description: 'Универсальное масло для бензиновых двигателей.').toMap());

    // Аккумуляторы
    await addProd(Product(categoryId: batteries, name: 'Asia 60Ah',   brand: 'Bosch', price: 6800, stockQuantity: 9, carBrand: 'Toyota', description: 'Аккумулятор для азиатских автомобилей, 60Ач.').toMap());
    await addProd(Product(categoryId: batteries, name: 'Silver 70Ah', brand: 'Varta', price: 7600, stockQuantity: 5, description: 'Аккумулятор повышенной ёмкости, 70Ач.').toMap());

    // Тормозная система
    await addProd(Product(categoryId: brakes, name: 'Тормозные колодки передние',    brand: 'Brembo', price: 2900, stockQuantity: 12, description: 'Комплект передних тормозных колодок.').toMap());
    await addProd(Product(categoryId: brakes, name: 'Тормозной диск вентилируемый',  brand: 'TRW',    price: 2100, stockQuantity: 0, inStock: false, description: 'Передний тормозной диск, временно нет в наличии.').toMap());
  }
}
