import 'package:flutter/material.dart';
import '../db/auth_service.dart';
import '../models/user_profile.dart';
import '../models/order.dart';
import '../theme/app_theme.dart';
import 'package:provider/provider.dart';
import '../providers/cart_provider.dart';
import 'auth_screen.dart';

/// Личный кабинет: кешбек, история заказов, редактирование профиля.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _auth = AuthService.instance;
  UserProfile? _profile;
  List<CustomerOrder> _orders = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final profile = await _auth.fetchProfile();
    final orderMaps = await _auth.fetchMyOrders();
    final orders = orderMaps.map(CustomerOrder.fromMap).toList();
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _orders = orders;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_auth.isLoggedIn) {
      return Scaffold(
        appBar: AppBar(title: const Text('Личный кабинет')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.account_circle_outlined, size: 72, color: Colors.grey),
                const SizedBox(height: 16),
                const Text('Войдите чтобы видеть историю покупок и копить кешбек',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16)),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AuthScreen()),
                  ).then((_) => _load()),
                  child: const Text('Войти / Зарегистрироваться'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Личный кабинет'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Выйти',
            onPressed: () async {
              await _auth.signOut();
              if (mounted) {
                context.read<CartProvider>().clear();
                setState(() {});
              }
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // ── Кешбек-карточка ─────────────────────
                  _CashbackCard(profile: _profile!),
                  const SizedBox(height: 16),

                  // ── Данные профиля ───────────────────────
                  _ProfileCard(
                    profile: _profile!,
                    onEdit: () => _editProfile(context),
                  ),
                  const SizedBox(height: 20),

                  // ── История заказов ──────────────────────
                  const Text('История заказов',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  if (_orders.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text('Заказов пока нет',
                            style: TextStyle(color: Colors.grey.shade500)),
                      ),
                    )
                  else
                    ..._orders.map((o) => _OrderHistoryCard(order: o)),
                ],
              ),
            ),
    );
  }

  Future<void> _editProfile(BuildContext context) async {
    final nameCtrl    = TextEditingController(text: _profile!.fullName);
    final phoneCtrl   = TextEditingController(text: _profile!.phone);
    final addressCtrl = TextEditingController(text: _profile!.address);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Редактировать профиль'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl,    decoration: const InputDecoration(labelText: 'ФИО')),
            const SizedBox(height: 10),
            TextField(controller: phoneCtrl,   keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Телефон')),
            const SizedBox(height: 10),
            TextField(controller: addressCtrl, decoration: const InputDecoration(labelText: 'Адрес доставки по умолчанию')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Отмена')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Сохранить')),
        ],
      ),
    );

    if (ok == true) {
      final updated = _profile!.copyWith(
        fullName: nameCtrl.text.trim(),
        phone: phoneCtrl.text.trim(),
        address: addressCtrl.text.trim(),
      );
      await _auth.updateProfile(updated);
      await _load();
    }
  }
}

class _CashbackCard extends StatelessWidget {
  final UserProfile profile;
  const _CashbackCard({required this.profile});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.accentOrange, Color(0xFFFF9A5C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 20),
              SizedBox(width: 8),
              Text('Кешбек-баланс', style: TextStyle(color: Colors.white70, fontSize: 14)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${profile.cashbackBalance.toStringAsFixed(0)} сом',
            style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            'До 30% от заказа · Начисляется 5% с каждой покупки',
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  final UserProfile profile;
  final VoidCallback onEdit;
  const _ProfileCard({required this.profile, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('Мои данные', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                const Spacer(),
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Изменить'),
                ),
              ],
            ),
            _row(Icons.person_outline, profile.fullName.isEmpty ? 'Не указано' : profile.fullName),
            _row(Icons.phone_outlined, profile.phone.isEmpty ? 'Не указано' : profile.phone),
            _row(Icons.location_on_outlined, profile.address.isEmpty ? 'Не указан' : profile.address),
          ],
        ),
      ),
    );
  }

  Widget _row(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(
          children: [
            Icon(icon, size: 18, color: Colors.grey),
            const SizedBox(width: 8),
            Expanded(child: Text(text, style: const TextStyle(fontSize: 14))),
          ],
        ),
      );
}

class _OrderHistoryCard extends StatelessWidget {
  final CustomerOrder order;
  const _OrderHistoryCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final statusColor = order.status == 'confirmed'
        ? Colors.green.shade600
        : order.status == 'cancelled'
            ? Colors.red.shade400
            : Colors.orange.shade700;
    final statusLabel = order.status == 'confirmed'
        ? 'Выполнен'
        : order.status == 'cancelled'
            ? 'Отменён'
            : 'В обработке';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(order.productName,
                    style: const TextStyle(fontWeight: FontWeight.w700))),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(statusLabel,
                      style: TextStyle(color: statusColor, fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(_formatDate(order.createdAt),
                style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${order.quantity} шт. × ${order.price.toStringAsFixed(0)} сом'),
                Text('${order.total.toStringAsFixed(0)} сом',
                    style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.accentOrange)),
              ],
            ),
            if (order.cashbackUsed > 0)
              Text('Списано кешбека: −${order.cashbackUsed.toStringAsFixed(0)} сом',
                  style: TextStyle(color: Colors.green.shade600, fontSize: 12)),
            if (order.cashbackEarned > 0)
              Text('Начислено кешбека: +${order.cashbackEarned.toStringAsFixed(0)} сом',
                  style: TextStyle(color: AppColors.accentOrange, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      return '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year}';
    } catch (_) {
      return iso;
    }
  }
}
