import 'package:flutter/material.dart';

import 'package:provider/provider.dart';
import '../db/catalog_service.dart';
import '../models/category.dart';
import '../models/product.dart';
import '../theme/app_theme.dart';
import '../widgets/filter_bottom_sheet.dart';
import '../widgets/product_card.dart';
import '../providers/cart_provider.dart';
import 'cart_screen.dart';
import 'garage_screen.dart';

class CategoryScreen extends StatefulWidget {
  final ProductCategory topCategory;
  const CategoryScreen({super.key, required this.topCategory});

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  final _service = CatalogService.instance;

  String? _selectedSubId;
  ProductFilter _filter = const ProductFilter();
  String? _garageBrand;
  bool _garageOnly = false;

  String? _streamedCategoryId;
  Stream<List<Product>>? _productsStream;

  late final Stream<List<ProductCategory>> _categoriesStream = _service.watchAllCategories();

  Stream<List<Product>> _productsStreamFor(String categoryId) {
    if (_streamedCategoryId != categoryId || _productsStream == null) {
      _streamedCategoryId = categoryId;
      _productsStream = _service.watchProductsByCategory(categoryId);
    }
    return _productsStream!;
  }

  @override
  void initState() {
    super.initState();
    getGarageBrand().then((value) {
      if (mounted) setState(() => _garageBrand = value);
    });
  }

  List<Product> _applyFilters(List<Product> products) {
    return products.where((p) {
      if (_filter.width != null && p.width != _filter.width) return false;
      if (_filter.profile != null && p.profile != _filter.profile) return false;
      if (_filter.diameter != null && p.diameter != _filter.diameter) return false;
      if (_filter.brand != null && p.brand != _filter.brand) return false;
      if (_filter.inStockOnly && !p.inStock) return false;
      if (_garageOnly && _garageBrand != null) {
        if (p.carBrand != null && p.carBrand != _garageBrand) return false;
      }
      return true;
    }).toList();
  }

  Future<void> _openFilters(String categoryId, String kind) async {
    final snapshot = await _service.watchProductsByCategory(categoryId).first;
    final brands = snapshot.map((p) => p.brand).toSet().toList()..sort();
    final result = await showFilterBottomSheet(
      context,
      kind: kind,
      brands: brands,
      current: _filter,
    );
    if (result != null) {
      setState(() => _filter = result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.topCategory.icon} ${widget.topCategory.name}'),
        actions: [
          Consumer<CartProvider>(
            builder: (_, cart, __) => Stack(
              children: [
                IconButton(
                  icon: const Icon(Icons.shopping_cart_outlined),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CartScreen()),
                  ),
                ),
                if (cart.totalCount > 0)
                  Positioned(
                    right: 6, top: 6,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
                      child: Text('${cart.totalCount}',
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      body: StreamBuilder<List<ProductCategory>>(
        stream: _categoriesStream,
        builder: (context, subSnap) {
          if (!subSnap.hasData) return const Center(child: CircularProgressIndicator());

          final subs = subSnap.data!.where((c) => c.parentId == widget.topCategory.id).toList();
          if (_selectedSubId == null && subs.isNotEmpty) {
            _selectedSubId = subs.first.id;
          }
          final hasMatchingSelection = subs.any((s) => s.id == _selectedSubId);
          if (subs.isNotEmpty && !hasMatchingSelection) {
            _selectedSubId = subs.first.id;
          }

          final activeCategoryId = _selectedSubId ?? widget.topCategory.id!;
          final activeKind = subs.isNotEmpty
              ? (subs.firstWhere((s) => s.id == _selectedSubId, orElse: () => subs.first)).kind
              : widget.topCategory.kind;

          return Column(
            children: [
              Row(
                children: [
                  if (subs.isNotEmpty)
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          itemCount: subs.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (context, i) {
                            final s = subs[i];
                            final selected = s.id == _selectedSubId;
                            return ChoiceChip(
                              label: Text('${s.icon} ${s.name}'),
                              selected: selected,
                              selectedColor: AppColors.accentOrange,
                              labelStyle: TextStyle(color: selected ? Colors.white : Colors.black87),
                              onSelected: (_) => setState(() => _selectedSubId = s.id),
                            );
                          },
                        ),
                      ),
                    ),
                  IconButton(
                    icon: const Icon(Icons.tune_rounded),
                    tooltip: 'Фильтры',
                    onPressed: () => _openFilters(activeCategoryId, activeKind),
                  ),
                  const SizedBox(width: 4),
                ],
              ),
              if (_garageBrand != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: _garageOnly,
                    activeColor: AppColors.accentOrange,
                    title: Text('Подбор под мой $_garageBrand'),
                    onChanged: (v) => setState(() => _garageOnly = v),
                  ),
                ),
              Expanded(
                child: StreamBuilder<List<Product>>(
                  stream: _productsStreamFor(activeCategoryId),
                  builder: (context, prodSnap) {
                    if (!prodSnap.hasData) return const Center(child: CircularProgressIndicator());
                    final products = _applyFilters(prodSnap.data!);
                    if (products.isEmpty) {
                      return Center(
                        child: Text('Ничего не найдено по выбранным фильтрам',
                            style: TextStyle(color: Colors.grey.shade500)),
                      );
                    }
                    return GridView.builder(
                      padding: const EdgeInsets.all(12),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 0.62,
                      ),
                      itemCount: products.length,
                      itemBuilder: (context, i) => ProductCard(product: products[i]),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
