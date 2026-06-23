import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../db/auth_service.dart';
import '../theme/app_theme.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);

  // Вход
  final _loginPhone = TextEditingController();
  final _loginPass  = TextEditingController();
  final _loginKey   = GlobalKey<FormState>();

  // Регистрация
  final _regName  = TextEditingController();
  final _regPhone = TextEditingController();
  final _regPass  = TextEditingController();
  final _regPass2 = TextEditingController();
  final _regKey   = GlobalKey<FormState>();

  bool _loading     = false;
  bool _obscureLog  = true;
  bool _obscureReg  = true;
  bool _obscureReg2 = true;

  @override
  void dispose() {
    _tabs.dispose();
    for (final c in [_loginPhone, _loginPass, _regName, _regPhone, _regPass, _regPass2]) {
      c.dispose();
    }
    super.dispose();
  }

  // ── Валидация номера ──────────────────────────────────
  String? _phoneVal(String? v) {
    if (v == null || v.trim().isEmpty) return 'Введите номер телефона';
    final digits = AuthService.normalizePhone(v);
    if (digits.length < 10) return 'Слишком короткий номер';
    return null;
  }

  // ── Вход ──────────────────────────────────────────────
  Future<void> _login() async {
    if (!_loginKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await AuthService.instance.signIn(
        phone: _loginPhone.text.trim(),
        password: _loginPass.text.trim(),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      _err(_friendlyError(e.toString()));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── Регистрация ───────────────────────────────────────
  Future<void> _register() async {
    if (!_regKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await AuthService.instance.signUp(
        phone: _regPhone.text.trim(),
        password: _regPass.text.trim(),
        fullName: _regName.text.trim(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Аккаунт создан! Войдите в систему.'),
          backgroundColor: AppColors.success,
        ));
        _tabs.animateTo(0);
        _loginPhone.text = _regPhone.text;
      }
    } catch (e) {
      _err(_friendlyError(e.toString()));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _err(String msg) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.red),
      );

  String _friendlyError(String raw) {
    if (raw.contains('already registered') || raw.contains('already been registered')) {
      return 'Этот номер уже зарегистрирован. Попробуйте войти.';
    }
    if (raw.contains('Invalid login') || raw.contains('invalid_credentials')) {
      return 'Неверный номер или пароль.';
    }
    if (raw.contains('Password should be')) {
      return 'Пароль должен быть не менее 6 символов.';
    }
    return 'Ошибка: ${raw.replaceAll('AuthException: ', '')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Личный кабинет'),
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: AppColors.accentOrange,
          tabs: const [Tab(text: 'Войти'), Tab(text: 'Регистрация')],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          // ════════ ВХОД ════════
          _Scroll(child: Form(
            key: _loginKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                _PhoneField(ctrl: _loginPhone, validator: _phoneVal),
                const SizedBox(height: 12),
                _PassField(
                  ctrl: _loginPass,
                  label: 'Пароль',
                  obscure: _obscureLog,
                  toggle: () => setState(() => _obscureLog = !_obscureLog),
                  validator: (v) => (v == null || v.isEmpty) ? 'Введите пароль' : null,
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _loading ? null : _login,
                  child: _loading
                      ? const _Spinner()
                      : const Text('Войти'),
                ),
                const SizedBox(height: 12),
                Center(
                  child: TextButton(
                    onPressed: () => _tabs.animateTo(1),
                    child: const Text('Нет аккаунта? Зарегистрироваться'),
                  ),
                ),
              ],
            ),
          )),

          // ════════ РЕГИСТРАЦИЯ ════════
          _Scroll(child: Form(
            key: _regKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Баннер с кешбеком
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.accentOrange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Row(
                    children: [
                      Text('🎁', style: TextStyle(fontSize: 28)),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Кешбек 5% с каждого заказа',
                                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                            SizedBox(height: 2),
                            Text('Регистрация занимает 30 секунд',
                                style: TextStyle(color: Colors.grey, fontSize: 13)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ФИО
                TextFormField(
                  controller: _regName,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Имя и фамилия',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Введите имя' : null,
                ),
                const SizedBox(height: 12),

                // Телефон
                _PhoneField(ctrl: _regPhone, validator: _phoneVal),
                const SizedBox(height: 12),

                // Пароль
                _PassField(
                  ctrl: _regPass,
                  label: 'Пароль',
                  obscure: _obscureReg,
                  toggle: () => setState(() => _obscureReg = !_obscureReg),
                  validator: (v) => (v == null || v.length < 6) ? 'Минимум 6 символов' : null,
                ),
                const SizedBox(height: 12),

                // Повтор пароля
                _PassField(
                  ctrl: _regPass2,
                  label: 'Повторите пароль',
                  obscure: _obscureReg2,
                  toggle: () => setState(() => _obscureReg2 = !_obscureReg2),
                  validator: (v) => v != _regPass.text ? 'Пароли не совпадают' : null,
                ),
                const SizedBox(height: 24),

                ElevatedButton(
                  onPressed: _loading ? null : _register,
                  child: _loading ? const _Spinner() : const Text('Создать аккаунт'),
                ),
                const SizedBox(height: 12),
                Center(
                  child: TextButton(
                    onPressed: () => _tabs.animateTo(0),
                    child: const Text('Уже есть аккаунт? Войти'),
                  ),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }
}

// ── Поле телефона с форматированием ──────────────────────
class _PhoneField extends StatelessWidget {
  final TextEditingController ctrl;
  final String? Function(String?)? validator;
  const _PhoneField({required this.ctrl, this.validator});

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: ctrl,
      keyboardType: TextInputType.phone,
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-() ]'))],
      decoration: const InputDecoration(
        labelText: 'Номер телефона',
        hintText: '+996 700 000 000',
        prefixIcon: Icon(Icons.phone_outlined),
      ),
      validator: validator,
    );
  }
}

// ── Поле пароля с кнопкой показать/скрыть ────────────────
class _PassField extends StatelessWidget {
  final TextEditingController ctrl;
  final String label;
  final bool obscure;
  final VoidCallback toggle;
  final String? Function(String?)? validator;
  const _PassField({required this.ctrl, required this.label, required this.obscure, required this.toggle, this.validator});

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: ctrl,
      obscureText: obscure,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
          onPressed: toggle,
        ),
      ),
      validator: validator,
    );
  }
}

class _Scroll extends StatelessWidget {
  final Widget child;
  const _Scroll({required this.child});
  @override
  Widget build(BuildContext context) =>
      SingleChildScrollView(padding: const EdgeInsets.all(20), child: child);
}

class _Spinner extends StatelessWidget {
  const _Spinner();
  @override
  Widget build(BuildContext context) =>
      const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white));
}
