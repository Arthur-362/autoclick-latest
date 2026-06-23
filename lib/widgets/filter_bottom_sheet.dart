import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Состояние фильтров каталога.
/// Для шин/дисков используются [width]/[profile]/[diameter],
/// для запчастей — [brand] и [inStockOnly] (см. ТЗ: "адаптивные фильтры").
class ProductFilter {
  final int? width;
  final int? profile;
  final int? diameter;
  final String? brand;
  final bool inStockOnly;

  const ProductFilter({
    this.width,
    this.profile,
    this.diameter,
    this.brand,
    this.inStockOnly = false,
  });

  bool get isEmpty => width == null && profile == null && diameter == null && brand == null && !inStockOnly;

  ProductFilter copyWith({
    int? width, bool resetWidth = false,
    int? profile, bool resetProfile = false,
    int? diameter, bool resetDiameter = false,
    String? brand, bool resetBrand = false,
    bool? inStockOnly,
  }) {
    return ProductFilter(
      width: resetWidth ? null : (width ?? this.width),
      profile: resetProfile ? null : (profile ?? this.profile),
      diameter: resetDiameter ? null : (diameter ?? this.diameter),
      brand: resetBrand ? null : (brand ?? this.brand),
      inStockOnly: inStockOnly ?? this.inStockOnly,
    );
  }
}

Future<ProductFilter?> showFilterBottomSheet(
  BuildContext context, {
  required String kind, // 'tires' | 'disks' | 'parts'
  required List<String> brands,
  required ProductFilter current,
}) {
  return showModalBottomSheet<ProductFilter>(
    context: context,
    backgroundColor: Colors.white,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (context) => _FilterSheet(kind: kind, brands: brands, initial: current),
  );
}

class _FilterSheet extends StatefulWidget {
  final String kind;
  final List<String> brands;
  final ProductFilter initial;
  const _FilterSheet({required this.kind, required this.brands, required this.initial});

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late ProductFilter filter;

  static const widths = [185, 195, 205, 215, 225];
  static const profiles = [45, 50, 55, 60, 65];
  static const diameters = [15, 16, 17, 18];

  @override
  void initState() {
    super.initState();
    filter = widget.initial;
  }

  Widget _chipsRow(String label, List<String> options, String? selected, void Function(String?) onTap) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8, runSpacing: 8,
          children: options.map((o) {
            final isSelected = o == selected;
            return ChoiceChip(
              label: Text(o),
              selected: isSelected,
              selectedColor: AppColors.accentOrange,
              labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.black87, fontSize: 13),
              onSelected: (_) => onTap(isSelected ? null : o),
            );
          }).toList(),
        ),
        const SizedBox(height: 18),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isTireLike = widget.kind == 'tires' || widget.kind == 'disks';

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(context).viewInsets.bottom + 24),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Фильтры', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                TextButton(
                  onPressed: () => setState(() => filter = const ProductFilter()),
                  child: const Text('Сбросить'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (isTireLike && widget.kind == 'tires') ...[
              _chipsRow('Ширина', widths.map((e) => '$e').toList(), filter.width?.toString(),
                  (v) => setState(() => filter = filter.copyWith(width: v != null ? int.parse(v) : null, resetWidth: v == null))),
              _chipsRow('Профиль', profiles.map((e) => '$e').toList(), filter.profile?.toString(),
                  (v) => setState(() => filter = filter.copyWith(profile: v != null ? int.parse(v) : null, resetProfile: v == null))),
              _chipsRow('Диаметр (R)', diameters.map((e) => '$e').toList(), filter.diameter?.toString(),
                  (v) => setState(() => filter = filter.copyWith(diameter: v != null ? int.parse(v) : null, resetDiameter: v == null))),
            ],
            if (widget.brands.isNotEmpty)
              _chipsRow('Производитель', widget.brands, filter.brand,
                  (v) => setState(() => filter = filter.copyWith(brand: v, resetBrand: v == null))),
            if (!isTireLike || widget.kind == 'parts')
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: filter.inStockOnly,
                activeColor: AppColors.accentOrange,
                title: const Text('Только в наличии'),
                onChanged: (v) => setState(() => filter = filter.copyWith(inStockOnly: v)),
              ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(filter),
              child: const Text('Показать результаты'),
            ),
          ],
        ),
      ),
    );
  }
}
