import 'package:flutter/material.dart';

class AppColors {
  // المدير: أسود ملكي + ذهبي
  static const adminBlack = Color(0xFF121212);
  static const adminGold = Color(0xFFD4AF37);

  // المعلمات: وردي + أبيض
  static const femalePink = Color(0xFFE91E63);
  static const femalePinkLight = Color(0xFFFCE4EC);

  // المعلمون: أزرق ملكي + أبيض
  static const maleBlue = Color(0xFF1565C0);
  static const maleBlueLight = Color(0xFFE3F2FD);
}

class AppTheme {
  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    fontFamily: 'Roboto',
    colorSchemeSeed: AppColors.adminGold,
    scaffoldBackgroundColor: Colors.white,
    appBarTheme: const AppBarTheme(centerTitle: true),
    cardTheme: const CardThemeData(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(14)),
      ),
    ),
  );

  static const pageTransitions = PageTransitionsTheme(builders: {
    TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
  });
}
