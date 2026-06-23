import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../db/catalog_service.dart';
import '../models/order.dart';
import '../models/product.dart';
import '../theme/app_theme.dart';
import 'success_checkmark.dart';

Future<void> showBuyBottomSheet(BuildContext context, Product product) {
  SystemSound.play(SystemSoundType.click);
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _BuyBottomSheet(product: product),
  );
}

class _BuyBottomSheet extends StatefulWidget {
  final Product product;
  const _BuyBottomSheet({required this.product});

  @override
  State<_BuyBottomSheet> createState() => _BuyBottomSheetState();
}

class _BuyBottomSheetState extends State<_BuyBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  bool _delivery = false;
  bool _submitting = false;
  bool _done = false;
  int _quantity = 1;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  int get _maxQty => widget.product.stockQuantity > 0 ? widget.product.stockQuantity : 99;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_delivery && _addressCtrl.text.trim().isEmpty) return;

    setState(() => _submitting = true);
    SystemSound.play(SystemSoundType.click);

    await CatalogService.instance.placeOrder(
      CustomerOrder(
        productId: widget.product.id!,
        productName: widget.product.name,
        productCategoryId: widget.product.categoryId,
        price: widget.product.price,
        quantity: _quantity,
        customerName: _nameCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        deliveryType: _delivery ? 'delivery' : 'pickup',
        address: _delivery ? _addressCtrl.text.trim() : null,
        createdAt: DateTime.now().toIso8601String(),
        status: 'new',
      ),
    );

    await Future.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _done = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;

    if (_done) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 36, 24, 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SuccessCheckmark(),
            const SizedBox(height: 20),
            const Text('Заказ оформлен!', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(
              'Мы свяжемся с вами по номеру ${_phoneCtrl.text.trim()}',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Готово'),
            ),
          ],
        ),
      );
    }

    final totalPrice = product.price * _quantity;

    return Padding(
      padding: EdgeInsets.only(
        left: 20, right: 20, top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40, height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(4)),
              ),
              Text(product.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(
                    '${product.price.toStringAsFixed(0)} сом / шт.',
                    style: const TextStyle(color: AppColors.accentOrange, fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  if (product.stockQuantity > 0) ...[
                    const SizedBox(width: 8),
                    Text(
                      'Остаток: ${product.stockQuantity} шт.',
                      style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),

              // --- Счётчик количества ---
              Row(
                children: [
                  const Text('Количество:', style: TextStyle(fontWeight: FontWeight.w600)),
                  const Spacer(),
                  IconButton(
                    onPressed: _quantity > 1 ? () => setState(() => _quantity--) : null,
                    icon: const Icon(Icons.remove_circle_outline),
                    color: AppColors.accentOrange,
                  ),
                  Text(
                    '$_quantity',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  IconButton(
                    onPressed: _quantity < _maxQty ? () => setState(() => _quantity++) : null,
                    icon: const Icon(Icons.add_circle_outline),
                    color: AppColors.accentOrange,
                  ),
                ],
              ),

              // --- Итого ---
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.accentOrange.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Итого:', style: TextStyle(fontWeight: FontWeight.w600)),
                    Text(
                      '${totalPrice.toStringAsFixed(0)} сом',
                      style: const TextStyle(
                        color: AppColors.accentOrange,
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _nameCtrl,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'ФИО'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Укажите имя' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Номер телефона', hintText: '+996 700 000 000'),
                validator: (v) => (v == null || v.trim().length < 6) ? 'Укажите номер телефона' : null,
              ),
              const SizedBox(height: 8),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _delivery,
                activeColor: AppColors.accentOrange,
                title: const Text('Доставка'),
                subtitle: Text(_delivery ? 'Курьер привезёт по адресу' : 'Самовывоз из магазина'),
                onChanged: (v) => setState(() => _delivery = v),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                child: _delivery
                    ? Padding(
                        padding: const EdgeInsets.only(top: 4, bottom: 4),
                        child: TextFormField(
                          controller: _addressCtrl,
                          decoration: const InputDecoration(labelText: 'Адрес доставки'),
                          validator: (v) => _delivery && (v == null || v.trim().isEmpty) ? 'Укажите адрес' : null,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const SizedBox(
                        width: 20, height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                      )
                    : Text('Оформить заказ · ${totalPrice.toStringAsFixed(0)} сом'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
