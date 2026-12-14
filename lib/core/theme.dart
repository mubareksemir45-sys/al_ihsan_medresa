import 'package:flutter/material.dart';

const Color kPrimary = Color(0xFF1B6B4A);

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: kPrimary,
      brightness: Brightness.light,
    ),
    fontFamily: 'NotoSansEthiopic',
    fontFamilyFallback: const ['NotoNaskhArabic'],
  );

  TextStyle? tall(TextStyle? s, [double size = 0]) {
    if (s == null) return null;
    return s.copyWith(height: 1.5, fontSize: size > 0 ? size : s.fontSize);
  }

  final tt = base.textTheme;
  return base.copyWith(
    scaffoldBackgroundColor: const Color(0xFFF6F7F5),
    textTheme: tt.copyWith(
      bodyLarge: tall(tt.bodyLarge, 17),
      bodyMedium: tall(tt.bodyMedium, 16),
      bodySmall: tall(tt.bodySmall, 14),
      titleLarge: tall(tt.titleLarge),
      titleMedium: tall(tt.titleMedium, 17),
      titleSmall: tall(tt.titleSmall, 15),
      labelLarge: tall(tt.labelLarge, 16),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: kPrimary,
      foregroundColor: Colors.white,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'NotoSansEthiopic',
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: Colors.white,
        height: 1.4,
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
      contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 16),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 54),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 54),
        textStyle: const TextStyle(fontSize: 17),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
  );
}
