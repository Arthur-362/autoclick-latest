import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../db/catalog_service.dart';
import '../models/category.dart';
import '../models/product.dart';
import '../providers/cart_provider.dart';
import '../widgets/product_card.dart';
import 'admin_screen.dart';
import 'cart_screen.dart';
import 'category_screen.dart';
import 'garage_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _service    = CatalogService.instance;
  final _searchCtrl = TextEditingController();
  Timer? _debounce;

  late final Stream<List<ProductCategory>> _categoriesStream = _service.watchAllCategories();
  List<Product> _searchResults = [];
  bool _searching = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      if (value.trim().isEmpty) {
        setState(() { _searching = false; _searchResults = []; });
        return;
      }
      final results = await _service.searchProducts(value.trim());
      if (!mounted) return;
      setState(() { _searching = true; _searchResults = results; });
    });
  }

  Future<void> _openAdmin() async {
    final controller = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Вход для администратора'),
        content: TextField(
          controller: controller,
          autofocus: true,
          obscureText: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'PIN-код (по умолчанию 1234)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Отмена')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text.trim() == '1234'),
            child: const Text('Войти'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AdminScreen()));
    } else if (ok == false && controller.text.isNotEmpty && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Неверный PIN-код')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('АвтоКлик'),
        actions: [
          // Профиль / кабинет
          IconButton(
            icon: const Icon(Icons.person_outline_rounded),
            tooltip: 'Личный кабинет',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ProfileScreen()),
            ),
          ),
          // Гараж
          IconButton(
            icon: const Icon(Icons.garage_rounded),
            tooltip: 'Мой гараж',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const GarageScreen()),
            ),
          ),
          // Корзина с бейджем
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.shopping_cart_outlined),
                tooltip: 'Корзина',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const CartScreen()),
                ),
              ),
              if (cart.totalCount > 0)
                Positioned(
                  right: 6, top: 6,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      color: Colors.redAccent,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${cart.totalCount}',
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
            ],
          ),
          // Админ
          IconButton(
            icon: const Icon(Icons.admin_panel_settings_outlined),
            tooltip: 'Админ-панель',
            onPressed: _openAdmin,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Шина, диск, артикул, бренд...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () { _searchCtrl.clear(); _onSearchChanged(''); },
                      )
                    : null,
              ),
            ),
          ),
          Expanded(child: _searching ? _buildSearchResults() : _buildCategories()),
        ],
      ),
    );
  }

  Widget _buildSearchResults() {
    if (_searchResults.isEmpty) {
      return Center(child: Text('Ничего не найдено', style: TextStyle(color: Colors.grey.shade500)));
    }
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 0.62,
      ),
      itemCount: _searchResults.length,
      itemBuilder: (context, i) => ProductCard(product: _searchResults[i]),
    );
  }

  Widget _buildCategories() {
    return StreamBuilder<List<ProductCategory>>(
      stream: _categoriesStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text('Ошибка: ${snapshot.error}'));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final categories = snapshot.data!.where((c) => c.isTopLevel).toList();
        if (categories.isEmpty) {
          return Center(child: Text('Каталог пуст.', style: TextStyle(color: Colors.grey.shade500)));
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Каталог', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.15,
              ),
              itemCount: categories.length,
              itemBuilder: (context, i) {
                final c = categories[i];
                return InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => CategoryScreen(topCategory: c)),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, 3))],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(c.icon, style: const TextStyle(fontSize: 36)),
                        const SizedBox(height: 10),
                        Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}
