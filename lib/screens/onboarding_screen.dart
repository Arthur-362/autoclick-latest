import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/app_theme.dart';
import 'home_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingSlide {
  final IconData icon;
  final String title;
  final String text;
  const _OnboardingSlide(this.icon, this.title, this.text);
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  final _player = AudioPlayer();
  int _index = 0;
  bool _dontShowAgain = false; // галочка «больше не показывать»

  final _slides = const [
    _OnboardingSlide(Icons.search_rounded, 'Умный поиск',
        'Находите шины, диски и запчасти по названию, бренду или артикулу за секунды'),
    _OnboardingSlide(Icons.bolt_rounded, 'Быстрый заказ',
        'Оформляйте покупку прямо из карточки товара — всего в 2–3 клика'),
    _OnboardingSlide(Icons.garage_rounded, 'Гараж',
        'Укажите марку своего авто один раз — каталог сам подстроится под вашу машину'),
  ];

  @override
  void initState() {
    super.initState();
    _playEngineSound();
  }

  /// Воспроизводит рёв мотора из assets/sounds/engine_roar.mp3.
  /// Если файл не найден — тихо пропускает, без ошибки в UI.
  Future<void> _playEngineSound() async {
    try {
      await _player.play(AssetSource('sounds/engine_roar.mp3'));
    } catch (_) {
      // Файл ещё не добавлен — ничего не делаем.
      // Когда положишь engine_roar.mp3 в assets/sounds/ — звук появится сам.
    }
  }

  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    // Сохраняем «больше не показывать» только если галочка стоит
    if (_dontShowAgain) {
      await prefs.setBool('onboarding_seen', true);
    } else {
      // Галочка не стоит — при следующем запуске онбординг покажется снова
      await prefs.setBool('onboarding_seen', false);
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.graphite,
      body: SafeArea(
        child: Column(
          children: [
            // Кнопка «Пропустить»
            Align(
              alignment: Alignment.topRight,
              child: TextButton(
                onPressed: _finish,
                child: const Text('Пропустить', style: TextStyle(color: Colors.white70)),
              ),
            ),

            // Слайды
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, i) {
                  final s = _slides[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 110, height: 110,
                          decoration: BoxDecoration(
                            color: AppColors.accentOrange.withOpacity(0.15),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(s.icon, size: 52, color: AppColors.accentOrange),
                        ),
                        const SizedBox(height: 36),
                        Text(s.title,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700),
                            textAlign: TextAlign.center),
                        const SizedBox(height: 14),
                        Text(s.text,
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 15, height: 1.4),
                            textAlign: TextAlign.center),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Точки-индикаторы
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_slides.length, (i) {
                final active = i == _index;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: active ? 22 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: active ? AppColors.accentOrange : Colors.white24,
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),
            const SizedBox(height: 20),

            // Галочка «Больше не показывать»
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: GestureDetector(
                onTap: () => setState(() => _dontShowAgain = !_dontShowAgain),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 22, height: 22,
                      decoration: BoxDecoration(
                        color: _dontShowAgain ? AppColors.accentOrange : Colors.transparent,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: _dontShowAgain ? AppColors.accentOrange : Colors.white38,
                          width: 2,
                        ),
                      ),
                      child: _dontShowAgain
                          ? const Icon(Icons.check, size: 14, color: Colors.white)
                          : null,
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'Больше не показывать',
                      style: TextStyle(color: Colors.white60, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Кнопка «Далее» / «Начать покупки»
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (_index == _slides.length - 1) {
                      _finish();
                    } else {
                      _controller.nextPage(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeInOut);
                    }
                  },
                  child: Text(_index == _slides.length - 1 ? 'Начать покупки' : 'Далее'),
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
