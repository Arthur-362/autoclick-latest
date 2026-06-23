import 'package:flutter/material.dart';

import '../db/auth_service.dart';
import '../db/catalog_service.dart';
import '../models/category.dart';
import '../models/order.dart';
import '../models/product.dart';
import '../theme/app_theme.dart';
import 'admin_category_form.dart';
import 'admin_product_form.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> with SingleTickerProviderStateMixin {
  final _service = CatalogService.instance;
  late final TabController _tabs = TabController(length: 4, vsync: this);
  late final Stream<List<ProductCategory>> _categoriesStream = _service.watchAllCategories();

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Админ-панель'),
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: AppColors.accentOrange,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Категории'),
            Tab(text: 'Товары'),
            Tab(text: 'Заказы'),
            Tab(text: 'Отчёты'),
          ],
        ),
      ),
      body: StreamBuilder<List<ProductCategory>>(
        stream: _categoriesStream,
        builder: (context, catSnap) {
          final categories = catSnap.data ?? [];
          final topCategories = categories.where((c) => c.isTopLevel).toList();

          return TabBarView(
            controller: _tabs,
            children: [

              // ══════════════════════════════════════════════
              // КАТЕГОРИИ
              // ══════════════════════════════════════════════
              !catSnap.hasData
                  ? const Center(child: CircularProgressIndicator())
                  : topCategories.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.category_outlined, size: 48, color: Colors.grey),
                              const SizedBox(height: 12),
                              const Text('Категорий пока нет'),
                              const SizedBox(height: 8),
                              TextButton.icon(
                                icon: const Icon(Icons.add),
                                label: const Text('Создать категорию'),
                                onPressed: () => _openCategoryForm(context, categories),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: topCategories.length,
                          itemBuilder: (context, i) {
                            final top = topCategories[i];
                            final subs = categories.where((c) => c.parentId == top.id).toList();
                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              child: ExpansionTile(
                                leading: Text(top.icon, style: const TextStyle(fontSize: 26)),
                                title: Text(top.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                                subtitle: Text(_kindLabel(top.kind), style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                                // Кнопки верхней категории
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined, color: AppColors.accentOrange),
                                      tooltip: 'Редактировать',
                                      onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                                        builder: (_) => AdminCategoryForm(editing: top),
                                      )),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                                      tooltip: 'Удалить',
                                      onPressed: () => _confirmDeleteCategory(top),
                                    ),
                                  ],
                                ),
                                children: [
                                  // Подкатегории
                                  ...subs.map((s) => ListTile(
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                                        leading: Text(s.icon, style: const TextStyle(fontSize: 22)),
                                        title: Text(s.name),
                                        trailing: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              icon: const Icon(Icons.edit_outlined, color: AppColors.accentOrange, size: 20),
                                              tooltip: 'Редактировать',
                                              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                                                builder: (_) => AdminCategoryForm(editing: s),
                                              )),
                                            ),
                                            IconButton(
                                              icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                                              onPressed: () => _confirmDeleteCategory(s),
                                            ),
                                          ],
                                        ),
                                      )),
                                  // Кнопка добавить подкатегорию
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                                    child: OutlinedButton.icon(
                                      icon: const Icon(Icons.add, size: 18),
                                      label: const Text('Добавить подкатегорию'),
                                      onPressed: () => Navigator.of(context).push(
                                        MaterialPageRoute(builder: (_) => AdminCategoryForm(parent: top)),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),

              // ══════════════════════════════════════════════
              // ТОВАРЫ
              // ══════════════════════════════════════════════
              StreamBuilder<List<Product>>(
                stream: _service.watchAllProducts(),
                builder: (context, prodSnap) {
                  if (!prodSnap.hasData) return const Center(child: CircularProgressIndicator());
                  final products = prodSnap.data!;

                  String categoryName(String id) {
                    final found = categories.where((c) => c.id == id);
                    return found.isEmpty ? '—' : found.first.name;
                  }

                  if (products.isEmpty) {
                    return const Center(child: Text('Товаров пока нет'));
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: products.length,
                    itemBuilder: (context, i) {
                      final p = products[i];
                      final stockColor = p.stockQuantity == 0
                          ? Colors.red.shade400
                          : p.stockQuantity <= 3
                              ? Colors.orange.shade600
                              : Colors.green.shade600;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => AdminProductForm(categories: categories, editing: p),
                          )),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                // Миниатюра фото
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: p.imageUrl != null
                                      ? Image.network(
                                          p.imageUrl!,
                                          width: 54, height: 54,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) => _photoPlaceholder(),
                                        )
                                      : _photoPlaceholder(),
                                ),
                                const SizedBox(width: 12),
                                // Название и детали
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(p.name,
                                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${categoryName(p.categoryId)} · ${p.brand}',
                                        style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${p.price.toStringAsFixed(0)} сом',
                                        style: const TextStyle(
                                            color: AppColors.accentOrange,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                // Правая часть: остаток + кнопки
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    // Бейдж остатка — нажимаемый
                                    GestureDetector(
                                      onTap: () => _editStock(context, p),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: stockColor.withOpacity(0.12),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: stockColor.withOpacity(0.3)),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text('${p.stockQuantity} шт.',
                                                style: TextStyle(color: stockColor, fontWeight: FontWeight.w700, fontSize: 12)),
                                            const SizedBox(width: 3),
                                            Icon(Icons.edit, size: 10, color: stockColor),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    // Кнопки редактировать / удалить
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        _iconBtn(
                                          Icons.edit_outlined,
                                          AppColors.accentOrange,
                                          () => Navigator.of(context).push(MaterialPageRoute(
                                            builder: (_) => AdminProductForm(categories: categories, editing: p),
                                          )),
                                        ),
                                        _iconBtn(
                                          Icons.delete_outline,
                                          Colors.red,
                                          () => _confirmDeleteProduct(p),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),

              // ══════════════════════════════════════════════
              // ЗАКАЗЫ
              // ══════════════════════════════════════════════
              StreamBuilder<List<CustomerOrder>>(
                stream: _service.watchOrders(),
                builder: (context, orderSnap) {
                  if (!orderSnap.hasData) return const Center(child: CircularProgressIndicator());
                  final orders = orderSnap.data!;
                  if (orders.isEmpty) {
                    return const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.receipt_long_outlined, size: 48, color: Colors.grey),
                          SizedBox(height: 12),
                          Text('Заказов пока нет'),
                        ],
                      ),
                    );
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: orders.length,
                    itemBuilder: (context, i) => _OrderCard(order: orders[i], service: _service),
                  );
                },
              ),

              // ══════════════════════════════════════════════
              // ОТЧЁТЫ
              // ══════════════════════════════════════════════
              _ReportsTab(service: _service, allCategories: categories),
            ],
          );
        },
      ),

      // FAB — только для вкладок «Категории» и «Товары»
      floatingActionButton: StreamBuilder<List<ProductCategory>>(
        stream: _categoriesStream,
        builder: (context, snap) {
          final cats = snap.data ?? [];
          return AnimatedBuilder(
            animation: _tabs,
            builder: (context, _) {
              if (_tabs.index >= 2) return const SizedBox.shrink();
              return FloatingActionButton(
                backgroundColor: AppColors.accentOrange,
                onPressed: () => _openCategoryForm(context, cats),
                child: const Icon(Icons.add),
              );
            },
          );
        },
      ),
    );
  }

  void _openCategoryForm(BuildContext context, List<ProductCategory> cats) {
    if (_tabs.index == 0) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AdminCategoryForm()));
    } else {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => AdminProductForm(categories: cats)));
    }
  }

  Widget _photoPlaceholder() => Container(
        width: 54, height: 54,
        color: Colors.grey.shade100,
        child: const Icon(Icons.image_outlined, color: Colors.grey, size: 24),
      );

  Widget _iconBtn(IconData icon, Color color, VoidCallback onTap) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Icon(icon, color: color, size: 20),
        ),
      );

  Future<void> _editStock(BuildContext context, Product product) async {
    final ctrl = TextEditingController(text: product.stockQuantity.toString());
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(product.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Остаток на складе', suffixText: 'шт.'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Отмена')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Сохранить')),
        ],
      ),
    );
    if (ok != true) return;
    final newQty = int.tryParse(ctrl.text.trim());
    if (newQty == null || newQty < 0) return;
    await _service.updateProduct(product.id!, {
      'stock_quantity': newQty,
      'in_stock': newQty > 0,
    });
  }

  Future<void> _confirmDeleteProduct(Product p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удалить товар?'),
        content: Text('«${p.name}» будет удалён безвозвратно.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Отмена')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (ok == true) await _service.deleteProduct(p.id!);
  }

  Future<void> _confirmDeleteCategory(ProductCategory c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удалить категорию?'),
        content: Text('«${c.name}» и все товары внутри будут удалены безвозвратно.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Отмена')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (ok == true) await _service.deleteCategory(c.id!);
  }

  String _kindLabel(String kind) {
    switch (kind) {
      case 'tires': return 'Шины';
      case 'disks': return 'Диски';
      default: return 'Запчасти';
    }
  }
}

// ─────────────────────────────────────────────
// Карточка заказа
// ─────────────────────────────────────────────
class _OrderCard extends StatefulWidget {
  final CustomerOrder order;
  final CatalogService service;
  const _OrderCard({required this.order, required this.service});

  @override
  State<_OrderCard> createState() => _OrderCardState();
}

class _OrderCardState extends State<_OrderCard> {
  bool _loading = false;

  Color get _statusColor {
    switch (widget.order.status) {
      case 'confirmed': return Colors.green.shade600;
      case 'cancelled': return Colors.red.shade400;
      default: return Colors.orange.shade700;
    }
  }

  String get _statusLabel {
    switch (widget.order.status) {
      case 'confirmed': return 'Подтверждён';
      case 'cancelled': return 'Отменён';
      default: return 'Новый';
    }
  }

  Future<void> _confirm() async {
    setState(() => _loading = true);
    try {
      await widget.service.confirmOrder(widget.order);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cancel() async {
    setState(() => _loading = true);
    await widget.service.cancelOrder(widget.order.id!);
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(o.productName,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(_statusLabel,
                      style: TextStyle(color: _statusColor, fontWeight: FontWeight.w700, fontSize: 12)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${_formatDate(o.createdAt)} · ${o.deliveryType == 'delivery' ? '🚚 Доставка' : '🏪 Самовывоз'}',
              style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
            ),
            const SizedBox(height: 8),
            _row('Клиент', o.customerName),
            _row('Телефон', o.phone),
            _row('Кол-во', '${o.quantity} шт.'),
            _row('Сумма', '${o.total.toStringAsFixed(0)} сом'),
            if (o.address != null) _row('Адрес', o.address!),
            if (o.status == 'new') ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _loading ? null : _cancel,
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                      child: const Text('Отменить'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _loading ? null : _confirm,
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.green.shade600),
                      child: _loading
                          ? const SizedBox(width: 18, height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Text('Подтвердить'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 2),
        child: Row(
          children: [
            Text('$label: ', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
            Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13))),
          ],
        ),
      );

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      return '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year} '
          '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return iso;
    }
  }
}

// ─────────────────────────────────────────────
// Вкладка «Отчёты»
// ─────────────────────────────────────────────
class _ReportsTab extends StatefulWidget {
  final CatalogService service;
  final List<ProductCategory> allCategories;
  const _ReportsTab({required this.service, required this.allCategories});

  @override
  State<_ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<_ReportsTab> {
  bool _loading = true;
  double _today = 0;
  double _total = 0;
  Map<String, double> _byCategory = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(_ReportsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final today = await widget.service.revenueToday();
    final total = await widget.service.revenueTotal();
    final byCat = await widget.service.revenueByCategory(widget.allCategories);
    if (!mounted) return;
    setState(() {
      _today = today;
      _total = total;
      _byCategory = byCat;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());

    final sorted = _byCategory.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final maxVal = sorted.isEmpty ? 1.0 : sorted.first.value;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(child: _StatCard(
                label: 'Выручка сегодня',
                value: '${_today.toStringAsFixed(0)} сом',
                icon: Icons.today_rounded,
                color: AppColors.accentOrange,
              )),
              const SizedBox(width: 12),
              Expanded(child: _StatCard(
                label: 'Всего выручка',
                value: '${_total.toStringAsFixed(0)} сом',
                icon: Icons.account_balance_wallet_rounded,
                color: Colors.green.shade600,
              )),
            ],
          ),
          const SizedBox(height: 24),
          const Text('Выручка по категориям', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text('Только подтверждённые заказы', style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
          const SizedBox(height: 14),
          if (sorted.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  'Нет данных.\nПодтвердите хотя бы один заказ.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey.shade400),
                ),
              ),
            )
          else
            ...sorted.map((e) {
              final fraction = maxVal == 0 ? 0.0 : e.value / maxVal;
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(e.key, style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text('${e.value.toStringAsFixed(0)} сом',
                            style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.accentOrange)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: fraction,
                        minHeight: 10,
                        backgroundColor: Colors.grey.shade200,
                        valueColor: const AlwaysStoppedAnimation<Color>(AppColors.accentOrange),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _StatCard({required this.label, required this.value, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 18)),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
        ],
      ),
    );
  }
}
