// ============================================================
// ФАЙЛ: lib/theme/app_theme.dart
// НАЗНАЧЕНИЕ: Глобальная тема приложения — цвета, стили кнопок,
//             полей ввода, карточек и AppBar.
//
// Чтобы изменить внешний вид всего приложения разом —
// редактируй только этот файл, остальные экраны подтянут изменения.
//
// ЦВЕТА:
//   AppColors.graphite      — тёмный фон AppBar и OnboardingScreen
//   AppColors.accentOrange  — акцентный цвет: кнопки, цены, фильтры
//   AppColors.background    — светло-серый фон большинства экранов
//   AppColors.success       — зелёный для галочки и подтверждения заказа
// ============================================================

import 'package:flutter/material.dart';

/// Палитра цветов проекта «АвтоКлик».
class AppColors {
  static const graphite     = Color(0xFF1E1E24); // тёмно-графитовый (AppBar, онбординг)
  static const accentOrange = Color(0xFFFF6B35); // фирменный оранжевый (кнопки, цены)
  static const background   = Color(0xFFF5F7FA); // светло-серый фон экранов
  static const success      = Color(0xFF2ECC71); // зелёный (анимация успеха, подтверждение)
}

class AppTheme {
  /// Светлая тема. Тёмной темы нет — приложение работает только в light mode.
  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.accentOrange,
        brightness: Brightness.light,
        primary: AppColors.accentOrange,
        surface: Colors.white,
      ),
    );

    return base.copyWith(
      // AppBar: тёмный фон, белый текст, без тени
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.graphite,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),

      // ElevatedButton: оранжевый, на всю ширину, скруглённые углы
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accentOrange,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(48), // минимальная высота 48px (Material guidelines)
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          elevation: 0,
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        ),
      ),

      // Card: белая, лёгкая тень, скруглённые углы
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 1.5,
        shadowColor: Colors.black.withOpacity(0.08),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),

      // TextFormField / TextField: белый фон, серая рамка, оранжевая при фокусе
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.accentOrange, width: 1.6),
        ),
      ),

      // ChoiceChip (фильтры, подкатегории): оранжевый при выборе
      chipTheme: base.chipTheme.copyWith(
        selectedColor: AppColors.accentOrange,
        labelStyle: const TextStyle(fontWeight: FontWeight.w500),
      ),
    );
  }
}
