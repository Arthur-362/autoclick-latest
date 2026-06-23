import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/product.dart';
import '../providers/cart_provider.dart';
import '../theme/app_theme.dart';
import 'cart_screen.dart';

class ProductDetailScreen extends StatelessWidget {
  final Product product;
  const ProductDetailScreen({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final inCart = cart.contains(product.id ?? '');
    final qty = inCart
        ? cart.items.firstWhere((i) => i.product.id == product.id).quantity
        : 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(product.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          Stack(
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
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Фото ─────────────────────────────────────
            if (product.imageUrl != null)
              SizedBox(
                width: double.infinity,
                height: 260,
                child: Image.network(
                  product.imageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _noPhoto(),
                ),
              )
            else
              _noPhoto(height: 180),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Название + бренд ─────────────────────
                  Text(product.name,
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(product.brand,
                      style: TextStyle(fontSize: 15, color: Colors.grey.shade600)),

                  // ── Размер (для шин) ─────────────────────
                  if (product.sizeLabel != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.accentOrange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(product.sizeLabel!,
                          style: const TextStyle(
                              color: AppColors.accentOrange,
                              fontWeight: FontWeight.w700,
                              fontSize: 15)),
                    ),
                  ],

                  const SizedBox(height: 16),

                  // ── Цена + наличие ───────────────────────
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('${product.price.toStringAsFixed(0)} сом',
                          style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              color: AppColors.accentOrange)),
                      const SizedBox(width: 12),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: product.inStock
                            ? Row(children: [
                                Icon(Icons.check_circle, color: Colors.green.shade600, size: 16),
                                const SizedBox(width: 4),
                                Text('В наличии: ${product.stockQuantity} шт.',
                                    style: TextStyle(color: Colors.green.shade600, fontSize: 13)),
                              ])
                            : Row(children: [
                                Icon(Icons.cancel_outlined, color: Colors.red.shade400, size: 16),
                                const SizedBox(width: 4),
                                Text('Нет в наличии',
                                    style: TextStyle(color: Colors.red.shade400, fontSize: 13)),
                              ]),
                      ),
                    ],
                  ),

                  // ── Марка авто ───────────────────────────
                  if (product.carBrand != null) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(Icons.directions_car_outlined, size: 16, color: Colors.grey.shade600),
                        const SizedBox(width: 6),
                        Text('Подходит для ${product.carBrand}',
                            style: TextStyle(color: Colors.grey.shade600, fontSize: 14)),
                      ],
                    ),
                  ],

                  // ── Описание ─────────────────────────────
                  if (product.description.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    const Text('Описание',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Text(product.description,
                        style: TextStyle(
                            fontSize: 15, color: Colors.grey.shade700, height: 1.5)),
                  ],

                  const SizedBox(height: 32),

                  // ── Кнопка / счётчик ─────────────────────
                  if (!product.inStock)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Center(
                        child: Text('Нет в наличии',
                            style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w600)),
                      ),
                    )
                  else if (!inCart)
                    ElevatedButton.icon(
                      onPressed: () {
                        context.read<CartProvider>().add(product);
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text('${product.name} добавлен в корзину'),
                          duration: const Duration(seconds: 1),
                          behavior: SnackBarBehavior.floating,
                        ));
                      },
                      icon: const Icon(Icons.add_shopping_cart_rounded),
                      label: const Text('Добавить в корзину'),
                    )
                  else
                    Column(
                      children: [
                        // Счётчик
                        Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.accentOrange.withOpacity(0.4)),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _circleBtn(Icons.remove,
                                  () => context.read<CartProvider>().decrement(product.id!)),
                              Text('$qty шт.',
                                  style: const TextStyle(
                                      fontSize: 18, fontWeight: FontWeight.w700)),
                              _circleBtn(Icons.add,
                                  () => context.read<CartProvider>().add(product)),
                            ],
                          ).paddingH(8),
                        ),
                        const SizedBox(height: 12),
                        // Перейти в корзину
                        OutlinedButton.icon(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const CartScreen()),
                          ),
                          icon: const Icon(Icons.shopping_cart_outlined),
                          label: Text('В корзине: ${(product.price * qty).toStringAsFixed(0)} сом'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.accentOrange,
                            side: const BorderSide(color: AppColors.accentOrange),
                            minimumSize: const Size.fromHeight(48),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _circleBtn(IconData icon, VoidCallback onTap) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(30),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, color: AppColors.accentOrange, size: 22),
        ),
      );

  Widget _noPhoto({double height = 260}) => Container(
        width: double.infinity,
        height: height,
        color: Colors.grey.shade100,
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.image_outlined, size: 52, color: Colors.grey),
            SizedBox(height: 8),
            Text('Фото недоступно', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
}

extension _Pad on Row {
  Widget paddingH(double h) => Padding(padding: EdgeInsets.symmetric(horizontal: h), child: this);
}
