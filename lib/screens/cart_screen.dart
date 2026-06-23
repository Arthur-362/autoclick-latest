import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../db/auth_service.dart';
import '../db/catalog_service.dart';
import '../models/order.dart';
import '../models/user_profile.dart';
import '../providers/cart_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/success_checkmark.dart';
import 'auth_screen.dart';

/// Экран корзины: список товаров, кешбек, оформление заказа.
class CartScreen extends StatefulWidget {
  const CartScreen({super.key});
  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _auth    = AuthService.instance;
  final _catalog = CatalogService.instance;

  final _nameCtrl    = TextEditingController();
  final _phoneCtrl   = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _formKey     = GlobalKey<FormState>();

  UserProfile? _profile;
  bool _delivery    = false;
  bool _useCashback = false;
  bool _submitting  = false;
  bool _done        = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final p = await _auth.fetchProfile();
    if (!mounted) return;
    setState(() {
      _profile = p;
      // Автозаполняем поля из профиля
      if (p != null) {
        _nameCtrl.text    = p.fullName;
        _phoneCtrl.text   = p.phone;
        _addressCtrl.text = p.address;
      }
    });
  }

  double _cashbackToUse(double total) {
    if (!_useCashback || _profile == null) return 0;
    return _auth.maxCashbackToUse(total, _profile!.cashbackBalance);
  }

  Future<void> _placeOrders(CartProvider cart) async {
    if (!_formKey.currentState!.validate()) return;
    if (_delivery && _addressCtrl.text.trim().isEmpty) return;

    setState(() => _submitting = true);

    final rawTotal   = cart.totalPrice;
    final cashbackOff = _cashbackToUse(rawTotal);
    // Кешбек делим пропорционально по товарам
    final cashbackRatio = rawTotal > 0 ? cashbackOff / rawTotal : 0.0;

    try {
      for (final item in cart.items) {
        final itemTotal    = item.total;
        final itemCashback = double.parse((itemTotal * cashbackRatio).toStringAsFixed(2));
        final paid         = itemTotal - itemCashback;
        final earned       = _auth.isLoggedIn
            ? double.parse(_auth.cashbackToEarn(paid).toStringAsFixed(2))
            : 0.0;

        await _catalog.placeOrder(CustomerOrder(
          userId:             _auth.currentUser?.id,
          productId:          item.product.id!,
          productName:        item.product.name,
          productCategoryId:  item.product.categoryId,
          price:              item.product.price,
          quantity:           item.quantity,
          cashbackUsed:       itemCashback,
          cashbackEarned:     earned,
          customerName:       _nameCtrl.text.trim(),
          phone:              _phoneCtrl.text.trim(),
          deliveryType:       _delivery ? 'delivery' : 'pickup',
          address:            _delivery ? _addressCtrl.text.trim() : null,
          createdAt:          DateTime.now().toIso8601String(),
        ));
      }

      // Применяем кешбек к балансу пользователя
      if (_auth.isLoggedIn && _profile != null) {
        final totalEarned = cart.items.fold<double>(0, (s, item) {
          final paid = item.total * (1 - cashbackRatio);
          return s + _auth.cashbackToEarn(paid);
        });
        await _auth.applyOrderCashback(
          userId:         _profile!.id,
          cashbackUsed:   cashbackOff,
          cashbackEarned: totalEarned,
        );
      }

      cart.clear();
      if (!mounted) return;
      setState(() { _submitting = false; _done = true; });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка: $e'), backgroundColor: Colors.red),
        );
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();

    if (_done) return _buildDone();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Корзина'),
        actions: [
          if (cart.items.isNotEmpty)
            TextButton(
              onPressed: () => cart.clear(),
              child: const Text('Очистить', style: TextStyle(color: Colors.white70)),
            ),
        ],
      ),
      body: cart.items.isEmpty
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.shopping_cart_outlined, size: 64, color: Colors.grey),
                  SizedBox(height: 12),
                  Text('Корзина пуста', style: TextStyle(fontSize: 16, color: Colors.grey)),
                ],
              ),
            )
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [

                  // ── Товары в корзине ─────────────────────
                  ...cart.items.map((item) => _CartItemTile(item: item, cart: cart)),
                  const SizedBox(height: 8),

                  // ── Кешбек (только для авторизованных) ──
                  if (_auth.isLoggedIn && _profile != null && _profile!.cashbackBalance > 0) ...[
                    Card(
                      child: SwitchListTile.adaptive(
                        value: _useCashback,
                        activeColor: AppColors.accentOrange,
                        onChanged: (v) => setState(() => _useCashback = v),
                        title: const Text('Использовать кешбек', style: TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(
                          'Баланс: ${_profile!.cashbackBalance.toStringAsFixed(0)} сом'
                          ' · спишем до ${_cashbackToUse(cart.totalPrice).toStringAsFixed(0)} сом (30%)',
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],

                  // ── Итог ────────────────────────────────
                  _TotalCard(
                    cart: cart,
                    cashbackOff: _cashbackToUse(cart.totalPrice),
                    willEarn: _auth.isLoggedIn
                        ? _auth.cashbackToEarn(cart.totalPrice - _cashbackToUse(cart.totalPrice))
                        : 0,
                    isLoggedIn: _auth.isLoggedIn,
                  ),
                  const SizedBox(height: 16),

                  // ── Данные покупателя ────────────────────
                  const Text('Данные для заказа',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  const SizedBox(height: 10),

                  // Подсказка незарегистрированному
                  if (!_auth.isLoggedIn)
                    GestureDetector(
                      onTap: () => Navigator.of(context)
                          .push(MaterialPageRoute(builder: (_) => const AuthScreen()))
                          .then((_) => _loadProfile()),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.accentOrange.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.accentOrange.withOpacity(0.3)),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.card_giftcard, color: AppColors.accentOrange),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Войдите чтобы получать 5% кешбека и автозаполнять данные',
                                style: TextStyle(color: AppColors.accentOrange, fontSize: 13),
                              ),
                            ),
                            Icon(Icons.chevron_right, color: AppColors.accentOrange),
                          ],
                        ),
                      ),
                    ),

                  TextFormField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(labelText: 'ФИО'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Укажите имя' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Телефон', hintText: '+996 700 000 000'),
                    validator: (v) => (v == null || v.trim().length < 6) ? 'Укажите телефон' : null,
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
                  if (_delivery) ...[
                    TextFormField(
                      controller: _addressCtrl,
                      decoration: const InputDecoration(labelText: 'Адрес доставки'),
                      validator: (v) => _delivery && (v == null || v.trim().isEmpty) ? 'Укажите адрес' : null,
                    ),
                    const SizedBox(height: 8),
                  ],
                  const SizedBox(height: 16),

                  ElevatedButton(
                    onPressed: _submitting ? null : () => _placeOrders(cart),
                    child: _submitting
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : Text('Оформить заказ · ${(cart.totalPrice - _cashbackToUse(cart.totalPrice)).toStringAsFixed(0)} сом'),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }

  Widget _buildDone() {
    return Scaffold(
      appBar: AppBar(title: const Text('Заказ оформлен')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SuccessCheckmark(),
              const SizedBox(height: 20),
              const Text('Заказ оформлен!',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text('Мы свяжемся с вами по номеру ${_phoneCtrl.text.trim()}',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey.shade600)),
              if (_auth.isLoggedIn) ...[
                const SizedBox(height: 8),
                Text('Кешбек начислится после подтверждения заказа менеджером',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
              ],
              const SizedBox(height: 28),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('В каталог'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Строка товара в корзине ───────────────────────────────
class _CartItemTile extends StatelessWidget {
  final dynamic item;
  final CartProvider cart;
  const _CartItemTile({required this.item, required this.cart});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.product.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text('${item.product.price.toStringAsFixed(0)} сом / шт.',
                      style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                ],
              ),
            ),
            // Счётчик
            Row(
              children: [
                _btn(Icons.remove, () => cart.decrement(item.product.id!)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text('${item.quantity}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
                _btn(Icons.add, () => cart.add(item.product)),
              ],
            ),
            const SizedBox(width: 8),
            // Сумма по позиции
            Text('${item.total.toStringAsFixed(0)}',
                style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.accentOrange)),
            IconButton(
              icon: const Icon(Icons.close, size: 18, color: Colors.grey),
              onPressed: () => cart.remove(item.product.id!),
            ),
          ],
        ),
      ),
    );
  }

  Widget _btn(IconData icon, VoidCallback onTap) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: 28, height: 28,
          decoration: BoxDecoration(
            color: AppColors.accentOrange.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 16, color: AppColors.accentOrange),
        ),
      );
}

// ── Итог ─────────────────────────────────────────────────
class _TotalCard extends StatelessWidget {
  final CartProvider cart;
  final double cashbackOff;
  final double willEarn;
  final bool isLoggedIn;
  const _TotalCard({required this.cart, required this.cashbackOff, required this.willEarn, required this.isLoggedIn});

  @override
  Widget build(BuildContext context) {
    final toPay = cart.totalPrice - cashbackOff;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.accentOrange.withOpacity(0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.accentOrange.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          _row('Товары (${cart.totalCount} шт.)', '${cart.totalPrice.toStringAsFixed(0)} сом'),
          if (cashbackOff > 0) _row('Кешбек', '−${cashbackOff.toStringAsFixed(0)} сом', color: Colors.green.shade600),
          const Divider(height: 16),
          _row('Итого', '${toPay.toStringAsFixed(0)} сом', bold: true, color: AppColors.accentOrange),
          if (isLoggedIn && willEarn > 0)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('+ ${willEarn.toStringAsFixed(0)} сом кешбека после подтверждения',
                  style: TextStyle(color: Colors.green.shade600, fontSize: 12)),
            ),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false, Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.normal)),
            Text(value, style: TextStyle(
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              color: color,
              fontSize: bold ? 16 : 14,
            )),
          ],
        ),
      );
}
