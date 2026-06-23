import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/product.dart';
import '../providers/cart_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/placeholder_image.dart';
import '../screens/product_detail_screen.dart';

class ProductCard extends StatelessWidget {
  final Product product;
  const ProductCard({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final inCart = cart.contains(product.id ?? '');

    return GestureDetector(
      // Нажатие на карточку → экран деталей товара
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ProductDetailScreen(product: product)),
      ),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PlaceholderImage(imageUrl: product.imageUrl),
              const SizedBox(height: 10),
              Text(product.name,
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              const SizedBox(height: 2),
              Text(product.sizeLabel ?? product.brand,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
              const SizedBox(height: 8),
              Text('${product.price.toStringAsFixed(0)} сом',
                  style: const TextStyle(
                      color: AppColors.accentOrange,
                      fontWeight: FontWeight.w800,
                      fontSize: 15)),
              const SizedBox(height: 8),
              if (!product.inStock)
                Text('Нет в наличии',
                    style: TextStyle(
                        color: Colors.red.shade400,
                        fontSize: 12,
                        fontWeight: FontWeight.w600))
              else if (inCart)
                _CartCounter(product: product, cart: cart)
              else
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(36)),
                    icon: const Icon(Icons.add_shopping_cart_rounded, size: 16),
                    label: const Text('В корзину', style: TextStyle(fontSize: 13)),
                    onPressed: () {
                      cart.add(product);
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text('${product.name} добавлен в корзину'),
                        duration: const Duration(seconds: 1),
                        behavior: SnackBarBehavior.floating,
                      ));
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CartCounter extends StatelessWidget {
  final Product product;
  final CartProvider cart;
  const _CartCounter({required this.product, required this.cart});

  @override
  Widget build(BuildContext context) {
    final qty = cart.items.firstWhere((i) => i.product.id == product.id).quantity;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _btn(Icons.remove, () => cart.decrement(product.id!)),
        Text('$qty', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        _btn(Icons.add, () => cart.add(product)),
      ],
    );
  }

  Widget _btn(IconData icon, VoidCallback onTap) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: 30, height: 30,
          decoration: BoxDecoration(
            color: AppColors.accentOrange.withOpacity(0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 16, color: AppColors.accentOrange),
        ),
      );
}
