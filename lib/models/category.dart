/// Модель категории каталога.
///
/// Названа [ProductCategory], а не "Category" — потому что имя "Category"
/// уже занято служебным классом из package:flutter/foundation.dart
/// (используется для аннотаций виджетов внутри самого Flutter SDK),
/// и одновременный импорт обоих привёл бы к ошибке компиляции
/// "imported from both ...".
///
/// [parentId] == null означает, что это категория верхнего уровня
/// (например, «Шины»). Если [parentId] заполнен — это подкатегория
/// (например, «Летние» внутри «Шины»).
///
/// [kind] определяет, какой набор адаптивных фильтров показывать
/// на экране каталога: 'tires' (шины), 'disks' (диски) или 'parts' (запчасти).
class ProductCategory {
  final String? id;
  final String name;
  final String? parentId;
  final String kind;
  final String icon;

  const ProductCategory({
    this.id,
    required this.name,
    this.parentId,
    required this.kind,
    this.icon = '📦',
  });

  bool get isTopLevel => parentId == null;

  /// Map для записи в Supabase (snake_case — соглашение об именовании
  /// колонок в PostgreSQL). id не передаём — база генерирует его сама.
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'parent_id': parentId,
      'kind': kind,
      'icon': icon,
    };
  }

  factory ProductCategory.fromMap(Map<String, dynamic> map) {
    return ProductCategory(
      id: map['id'] as String?,
      name: map['name'] as String? ?? '',
      parentId: map['parent_id'] as String?,
      kind: map['kind'] as String? ?? 'parts',
      icon: map['icon'] as String? ?? '📦',
    );
  }
}
