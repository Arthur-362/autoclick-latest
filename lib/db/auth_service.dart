// Регистрация и вход по номеру телефона.
// Supabase Auth требует email — конвертируем номер в виртуальный email:
// +996700123456 → 996700123456@autoclick.local
// Пользователь вводит только телефон и пароль, email скрыт.

import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_profile.dart';

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final _client = Supabase.instance.client;

  static const double cashbackPercent  = 0.05; // 5% с каждого заказа
  static const double cashbackMaxRatio = 0.30; // максимум 30% оплаты кешбеком

  User? get currentUser => _client.auth.currentUser;
  bool  get isLoggedIn  => currentUser != null;

  Stream<AuthState> get authStateStream => _client.auth.onAuthStateChange;

  /// Приводим номер к единому виду: только цифры, без +/пробелов/скобок.
  /// +996 700 12-34-56 → 996700123456
  static String normalizePhone(String phone) =>
      phone.replaceAll(RegExp(r'[^\d]'), '');

  /// Виртуальный email из номера телефона.
  static String _phoneToEmail(String phone) =>
      '${normalizePhone(phone)}@autoclick.local';

  // ── Регистрация ───────────────────────────────────────
  Future<void> signUp({
    required String phone,
    required String password,
    required String fullName,
  }) async {
    final email = _phoneToEmail(phone);
    await _client.auth.signUp(
      email: email,
      password: password,
      data: {
        'full_name': fullName,
        'phone': normalizePhone(phone),
      },
    );
    // Профиль (user_profiles) создаётся автоматически через триггер в БД
  }

  // ── Вход ──────────────────────────────────────────────
  Future<void> signIn({required String phone, required String password}) async {
    await _client.auth.signInWithPassword(
      email: _phoneToEmail(phone),
      password: password,
    );
  }

  // ── Выход ─────────────────────────────────────────────
  Future<void> signOut() async => _client.auth.signOut();

  // ── Профиль ───────────────────────────────────────────
  Future<UserProfile?> fetchProfile() async {
    final uid = currentUser?.id;
    if (uid == null) return null;
    try {
      final row = await _client.from('user_profiles').select().eq('id', uid).single();
      return UserProfile.fromMap(row);
    } catch (_) {
      return null;
    }
  }

  Future<void> updateProfile(UserProfile profile) async {
    await _client.from('user_profiles').update(profile.toMap()).eq('id', profile.id);
  }

  // ── История заказов ───────────────────────────────────
  Future<List<Map<String, dynamic>>> fetchMyOrders() async {
    final uid = currentUser?.id;
    if (uid == null) return [];
    final rows = await _client
        .from('orders')
        .select()
        .eq('user_id', uid)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows as List);
  }

  // ── Кешбек ────────────────────────────────────────────

  double maxCashbackToUse(double orderTotal, double balance) {
    final maxByOrder = orderTotal * cashbackMaxRatio;
    return balance < maxByOrder ? balance : maxByOrder;
  }

  double cashbackToEarn(double paidAmount) =>
      (paidAmount * cashbackPercent * 100).roundToDouble() / 100;

  Future<void> applyOrderCashback({
    required String userId,
    required double cashbackUsed,
    required double cashbackEarned,
  }) async {
    final row = await _client
        .from('user_profiles')
        .select('cashback_balance')
        .eq('id', userId)
        .single();
    final current    = (row['cashback_balance'] as num?)?.toDouble() ?? 0;
    final newBalance = current - cashbackUsed + cashbackEarned;
    await _client
        .from('user_profiles')
        .update({'cashback_balance': newBalance < 0 ? 0.0 : newBalance})
        .eq('id', userId);
  }
}
