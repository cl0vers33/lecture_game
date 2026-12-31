import 'package:flutter/material.dart';

/// 全局配色：深紫底 + 金黄辅色 + 洋红强调，漫画分镜风格。
class AppColors {
  static const Color bg = Color(0xFF2A1B3D);
  static const Color bgDeep = Color(0xFF171021);
  static const Color ink = Color(0xFF08050E);
  static const Color gold = Color(0xFFF5C542);
  static const Color magenta = Color(0xFFE23E57);
  static const Color paper = Color(0xFFF4EDE4);
  static const Color text = Color(0xFFF7F2FF);
  static const Color textDim = Color(0xFFB7A6D4);
  static const Color hp = Color(0xFFE23E57);
  static const Color sp = Color(0xFF49C9F0);
  static const Color good = Color(0xFF58D68D);
  static const Color perfect = Color(0xFFFFD54F);
}

ThemeData buildAppTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.bgDeep,
    colorScheme: base.colorScheme.copyWith(
      primary: AppColors.gold,
      secondary: AppColors.magenta,
      surface: AppColors.bg,
    ),
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.text,
      displayColor: AppColors.text,
    ),
    splashColor: AppColors.gold.withValues(alpha: 0.12),
    highlightColor: Colors.transparent,
  );
}

class AppTextStyles {
  static const TextStyle display = TextStyle(
    fontSize: 40,
    fontWeight: FontWeight.w900,
    letterSpacing: 2,
    color: AppColors.text,
    height: 1.0,
  );

  static const TextStyle heading = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w900,
    letterSpacing: 1,
    color: AppColors.text,
  );

  static const TextStyle label = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w700,
    letterSpacing: 2,
    color: AppColors.textDim,
  );

  static const TextStyle body = TextStyle(
    fontSize: 13,
    height: 1.5,
    color: AppColors.textDim,
  );

  static const TextStyle number = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w900,
    color: AppColors.text,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}
