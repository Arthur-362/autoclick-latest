import 'package:flutter/material.dart';

import '../db/catalog_service.dart';
import '../db/storage_service.dart';
import '../models/category.dart';
import '../models/product.dart';
import '../screens/garage_screen.dart';
import '../theme/app_theme.dart';

class AdminProductForm extends StatefulWidget {
  final List<ProductCategory> categories;
  final Product? editing; // передаётся при редактировании
  const AdminProductForm({super.key, required this.categories, this.editing});

  @override
  State<AdminProductForm> createState() => _AdminProductFormState();
}

class _AdminProductFormState extends State<AdminProductForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _brandCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _imageCtrl;
  late final TextEditingController _widthCtrl;
  late final TextEditingController _profileCtrl;
  late final TextEditingController _diameterCtrl;
  late final TextEditingController _stockCtrl;

  ProductCategory? _selectedCategory;
  String? _carBrand;
  bool _saving = false;
  bool _uploadingPhoto = false;

  bool get _isEditing => widget.editing != null;

  List<ProductCategory> get _selectableCategories {
    final subs = widget.categories.where((c) => !c.isTopLevel).toList();
    return subs.isNotEmpty ? subs : widget.categories;
  }

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    _nameCtrl    = TextEditingController(text: e?.name ?? '');
    _brandCtrl   = TextEditingController(text: e?.brand ?? '');
    _priceCtrl   = TextEditingController(text: e != null ? e.price.toStringAsFixed(0) : '');
    _descCtrl    = TextEditingController(text: e?.description ?? '');
    _imageCtrl   = TextEditingController(text: e?.imageUrl ?? '');
    _widthCtrl   = TextEditingController(text: e?.width?.toString() ?? '');
    _profileCtrl = TextEditingController(text: e?.profile?.toString() ?? '');
    _diameterCtrl= TextEditingController(text: e?.diameter?.toString() ?? '');
    _stockCtrl   = TextEditingController(text: e?.stockQuantity.toString() ?? '0');
    _carBrand    = e?.carBrand;

    if (e != null) {
      _selectedCategory = _selectableCategories.firstWhere(
        (c) => c.id == e.categoryId,
        orElse: () => _selectableCategories.isNotEmpty ? _selectableCategories.first : widget.categories.first,
      );
    } else if (_selectableCategories.isNotEmpty) {
      _selectedCategory = _selectableCategories.first;
    }

    _imageCtrl.addListener(() => setState(() {})); // для обновления превью
  }

  @override
  void dispose() {
    for (final c in [_nameCtrl, _brandCtrl, _priceCtrl, _descCtrl, _imageCtrl,
                     _widthCtrl, _profileCtrl, _diameterCtrl, _stockCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    setState(() => _uploadingPhoto = true);
    try {
      final url = await StorageService.instance.pickAndUpload();
      if (url != null) {
        _imageCtrl.text = url;
        setState(() {});
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка загрузки: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  Widget _photoBtn(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.55),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 14),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _selectedCategory == null) return;
    setState(() => _saving = true);

    final qty   = int.tryParse(_stockCtrl.text.trim()) ?? 0;
    final imgUrl = _imageCtrl.text.trim().isEmpty ? null : _imageCtrl.text.trim();

    final product = Product(
      categoryId:    _selectedCategory!.id!,
      name:          _nameCtrl.text.trim(),
      brand:         _brandCtrl.text.trim(),
      price:         double.tryParse(_priceCtrl.text.trim().replaceAll(',', '.')) ?? 0,
      description:   _descCtrl.text.trim(),
      imageUrl:      imgUrl,
      carBrand:      _carBrand,
      width:         int.tryParse(_widthCtrl.text.trim()),
      profile:       int.tryParse(_profileCtrl.text.trim()),
      diameter:      int.tryParse(_diameterCtrl.text.trim()),
      inStock:       qty > 0,
      stockQuantity: qty,
    );

    if (_isEditing) {
      await CatalogService.instance.updateProductFull(widget.editing!.id!, product);
    } else {
      await CatalogService.instance.addProduct(product);
    }

    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isTire = _selectedCategory?.kind == 'tires';
    final imageUrl = _imageCtrl.text.trim();

    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Редактировать товар' : 'Новый товар')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [

              // ── Фото товара ──────────────────────────────
              GestureDetector(
                onTap: _uploadingPhoto ? null : _pickPhoto,
                child: Container(
                  height: 190,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  clipBehavior: Clip.hardEdge,
                  child: _uploadingPhoto
                      ? const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircularProgressIndicator(),
                              SizedBox(height: 10),
                              Text('Загружаем фото...', style: TextStyle(color: Colors.grey)),
                            ],
                          ),
                        )
                      : imageUrl.isNotEmpty
                          ? Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.network(
                                  imageUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.broken_image_outlined, size: 40, color: Colors.grey),
                                        SizedBox(height: 6),
                                        Text('Не удалось загрузить', style: TextStyle(color: Colors.grey, fontSize: 13)),
                                      ],
                                    ),
                                  ),
                                ),
                                // Кнопка «Изменить» поверх фото
                                Positioned(
                                  bottom: 8, right: 8,
                                  child: Row(
                                    children: [
                                      _photoBtn(Icons.edit, 'Изменить', _pickPhoto),
                                      const SizedBox(width: 6),
                                      _photoBtn(Icons.delete, 'Удалить', () => setState(() => _imageCtrl.clear())),
                                    ],
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add_photo_alternate_outlined, size: 44, color: Colors.grey.shade400),
                                const SizedBox(height: 8),
                                Text('Нажмите чтобы добавить фото', style: TextStyle(color: Colors.grey.shade500, fontSize: 14)),
                                const SizedBox(height: 4),
                                Text('из галереи телефона', style: TextStyle(color: Colors.grey.shade400, fontSize: 12)),
                              ],
                            ),
                ),
              ),
              const SizedBox(height: 16),

              // ── Категория ─────────────────────────────────
              if (_selectableCategories.isEmpty)
                const Text('Сначала создайте хотя бы одну категорию.')
              else
                DropdownButtonFormField<ProductCategory>(
                  value: _selectedCategory,
                  // isExpanded — растягивает содержимое на всю ширину поля,
                  // иначе строка "иконка + название + стрелочка ▼" может
                  // не поместиться и Flutter покажет полосатую полоску
                  // "A RenderFlex overflowed".
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Категория'),
                  items: _selectableCategories
                      .map((c) => DropdownMenuItem(
                            value: c,
                            child: Text(
                              '${c.icon} ${c.name}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedCategory = v),
                ),
              const SizedBox(height: 12),

              // ── Название ──────────────────────────────────
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Название товара'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Введите название' : null,
              ),
              const SizedBox(height: 12),

              // ── Производитель ─────────────────────────────
              TextFormField(
                controller: _brandCtrl,
                decoration: const InputDecoration(labelText: 'Производитель'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Введите производителя' : null,
              ),
              const SizedBox(height: 12),

              // ── Цена + Остаток рядом ──────────────────────
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _priceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Цена, сом', suffixText: 'сом'),
                      validator: (v) => (v == null || double.tryParse(v.replaceAll(',', '.')) == null)
                          ? 'Введите цену'
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _stockCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Остаток', suffixText: 'шт.'),
                      validator: (v) => (v == null || int.tryParse(v.trim()) == null)
                          ? 'Целое число'
                          : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // ── Описание ──────────────────────────────────
              TextFormField(
                controller: _descCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Описание',
                  alignLabelWithHint: true,
                ),
              ),

              // ── Размеры шины (только для tires) ──────────
              if (isTire) ...[
                const SizedBox(height: 12),
                const Text('Размер шины', style: TextStyle(color: Colors.grey, fontSize: 13)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(child: TextFormField(
                      controller: _widthCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Ширина'),
                    )),
                    const Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Text('/')),
                    Expanded(child: TextFormField(
                      controller: _profileCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Профиль'),
                    )),
                    const Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Text('R')),
                    Expanded(child: TextFormField(
                      controller: _diameterCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Диаметр'),
                    )),
                  ],
                ),
              ],
              const SizedBox(height: 12),

              // ── Марка авто ────────────────────────────────
              DropdownButtonFormField<String?>(
                value: _carBrand,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Подходит для марки авто'),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('Универсальный (все марки)', overflow: TextOverflow.ellipsis),
                  ),
                  ...garageBrands.map((b) => DropdownMenuItem(
                        value: b,
                        child: Text(b, overflow: TextOverflow.ellipsis),
                      )),
                ],
                onChanged: (v) => setState(() => _carBrand = v),
              ),
              const SizedBox(height: 28),

              // ── Кнопка сохранить ──────────────────────────
              ElevatedButton(
                onPressed: (_saving || _selectableCategories.isEmpty) ? null : _save,
                style: _isEditing
                    ? ElevatedButton.styleFrom(backgroundColor: Colors.green.shade600)
                    : null,
                child: _saving
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(_isEditing ? '💾  Сохранить изменения' : 'Создать товар'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
