/// Модель товара (шина, диск или автозапчасть).
///
/// Поля [width], [profile], [diameter] заполняются только для шин,
/// остальные товары их игнорируют (остаются null).
/// [carBrand] == null означает «универсальный товар, подходит для любой марки».
/// [stockQuantity] — остаток на складе; null = не ограничен (legacy-совместимость).
class Product {
  final String? id;
  final String categoryId;
  final String name;
  final String brand;
  final double price;
  final String description;
  final String? imageUrl;
  final String? carBrand;
  final int? width;
  final int? profile;
  final int? diameter;
  final bool inStock;
  final int stockQuantity; // остаток на складе

  const Product({
    this.id,
    required this.categoryId,
    required this.name,
    required this.brand,
    required this.price,
    this.description = '',
    this.imageUrl,
    this.carBrand,
    this.width,
    this.profile,
    this.diameter,
    this.inStock = true,
    this.stockQuantity = 0,
  });

  /// Краткая строка с размерностью шины, например "205/55 R16".
  String? get sizeLabel {
    if (width == null || profile == null || diameter == null) return null;
    return '$width/$profile R$diameter';
  }

  Map<String, dynamic> toMap() {
    return {
      'category_id': categoryId,
      'name': name,
      'brand': brand,
      'price': price,
      'description': description,
      'image_url': imageUrl,
      'car_brand': carBrand,
      'width': width,
      'profile': profile,
      'diameter': diameter,
      'in_stock': inStock,
      'stock_quantity': stockQuantity,
    };
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] as String?,
      categoryId: map['category_id'] as String? ?? '',
      name: map['name'] as String? ?? '',
      brand: map['brand'] as String? ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0,
      description: map['description'] as String? ?? '',
      imageUrl: map['image_url'] as String?,
      carBrand: map['car_brand'] as String?,
      width: (map['width'] as num?)?.toInt(),
      profile: (map['profile'] as num?)?.toInt(),
      diameter: (map['diameter'] as num?)?.toInt(),
      inStock: map['in_stock'] as bool? ?? true,
      stockQuantity: (map['stock_quantity'] as num?)?.toInt() ?? 0,
    );
  }
}
