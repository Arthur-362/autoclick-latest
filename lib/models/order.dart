class CustomerOrder {
  final String? id;
  final String? userId;           // null = гость
  final String productId;
  final String productName;
  final String? productCategoryId;
  final double price;
  final int quantity;
  final double cashbackUsed;      // сколько кешбека потрачено
  final double cashbackEarned;    // сколько кешбека начислено (5%)
  final String customerName;
  final String phone;
  final String deliveryType;
  final String? address;
  final String createdAt;
  final String status;

  const CustomerOrder({
    this.id,
    this.userId,
    required this.productId,
    required this.productName,
    this.productCategoryId,
    required this.price,
    this.quantity = 1,
    this.cashbackUsed = 0,
    this.cashbackEarned = 0,
    required this.customerName,
    required this.phone,
    required this.deliveryType,
    this.address,
    required this.createdAt,
    this.status = 'new',
  });

  // Итоговая сумма к оплате (уже после вычета кешбека)
  double get total => price * quantity - cashbackUsed;

  Map<String, dynamic> toMap() => {
        'user_id': userId,
        'product_id': productId,
        'product_name': productName,
        'product_category_id': productCategoryId,
        'price': price,
        'quantity': quantity,
        'cashback_used': cashbackUsed,
        'cashback_earned': cashbackEarned,
        'customer_name': customerName,
        'phone': phone,
        'delivery_type': deliveryType,
        'address': address,
        'created_at': createdAt,
        'status': status,
      };

  factory CustomerOrder.fromMap(Map<String, dynamic> m) => CustomerOrder(
        id: m['id'] as String?,
        userId: m['user_id'] as String?,
        productId: m['product_id'] as String? ?? '',
        productName: m['product_name'] as String? ?? '',
        productCategoryId: m['product_category_id'] as String?,
        price: (m['price'] as num?)?.toDouble() ?? 0,
        quantity: (m['quantity'] as num?)?.toInt() ?? 1,
        cashbackUsed: (m['cashback_used'] as num?)?.toDouble() ?? 0,
        cashbackEarned: (m['cashback_earned'] as num?)?.toDouble() ?? 0,
        customerName: m['customer_name'] as String? ?? '',
        phone: m['phone'] as String? ?? '',
        deliveryType: m['delivery_type'] as String? ?? 'pickup',
        address: m['address'] as String?,
        createdAt: m['created_at'] as String? ?? '',
        status: m['status'] as String? ?? 'new',
      );

  CustomerOrder copyWith({String? status}) => CustomerOrder(
        id: id, userId: userId, productId: productId, productName: productName,
        productCategoryId: productCategoryId, price: price, quantity: quantity,
        cashbackUsed: cashbackUsed, cashbackEarned: cashbackEarned,
        customerName: customerName, phone: phone, deliveryType: deliveryType,
        address: address, createdAt: createdAt, status: status ?? this.status,
      );
}
