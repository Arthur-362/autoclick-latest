import 'package:flutter/material.dart';

import '../db/catalog_service.dart';
import '../models/category.dart';

class AdminCategoryForm extends StatefulWidget {
  final ProductCategory? parent;   // передаётся при создании подкатегории
  final ProductCategory? editing;  // передаётся при редактировании существующей
  const AdminCategoryForm({super.key, this.parent, this.editing});

  @override
  State<AdminCategoryForm> createState() => _AdminCategoryFormState();
}

class _AdminCategoryFormState extends State<AdminCategoryForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _iconCtrl;
  late String _kind;
  bool _saving = false;

  bool get _isEditing => widget.editing != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      _nameCtrl = TextEditingController(text: widget.editing!.name);
      _iconCtrl = TextEditingController(text: widget.editing!.icon);
      _kind = widget.editing!.kind;
    } else {
      _nameCtrl = TextEditingController();
      _iconCtrl = TextEditingController(text: '📦');
      _kind = widget.parent?.kind ?? 'parts';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _iconCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final icon = _iconCtrl.text.trim().isEmpty ? '📦' : _iconCtrl.text.trim();

    if (_isEditing) {
      await CatalogService.instance.updateCategory(widget.editing!.id!, {
        'name': _nameCtrl.text.trim(),
        'icon': icon,
        'kind': _kind,
      });
    } else {
      await CatalogService.instance.addCategory(ProductCategory(
        name: _nameCtrl.text.trim(),
        parentId: widget.parent?.id,
        kind: _kind,
        icon: icon,
      ));
    }

    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isSub = widget.parent != null || (widget.editing?.parentId != null);

    String title;
    if (_isEditing) {
      title = 'Редактировать категорию';
    } else if (isSub) {
      title = 'Новая подкатегория';
    } else {
      title = 'Новая категория';
    }

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.parent != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Внутри: ${widget.parent!.icon} ${widget.parent!.name}',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ),

              // Иконка + название рядом
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Поле иконки — узкое
                  SizedBox(
                    width: 80,
                    child: TextFormField(
                      controller: _iconCtrl,
                      style: const TextStyle(fontSize: 28),
                      textAlign: TextAlign.center,
                      decoration: const InputDecoration(
                        labelText: 'Иконка',
                        helperText: 'Эмодзи',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(labelText: 'Название категории'),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Введите название' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Тип фильтров — только для категорий верхнего уровня
              if (!isSub)
                DropdownButtonFormField<String>(
                  value: _kind,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Тип фильтров'),
                  items: const [
                    DropdownMenuItem(
                      value: 'tires',
                      child: Text('Шины (ширина/профиль/диаметр)', overflow: TextOverflow.ellipsis),
                    ),
                    DropdownMenuItem(
                      value: 'disks',
                      child: Text('Диски (производитель)', overflow: TextOverflow.ellipsis),
                    ),
                    DropdownMenuItem(
                      value: 'parts',
                      child: Text('Запчасти (производитель/наличие)', overflow: TextOverflow.ellipsis),
                    ),
                  ],
                  onChanged: (v) => setState(() => _kind = v ?? 'parts'),
                ),

              const SizedBox(height: 28),
              ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(_isEditing ? 'Сохранить изменения' : 'Создать'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
