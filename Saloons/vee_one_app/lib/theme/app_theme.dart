import 'package:flutter/material.dart';

/// Design tokens derived directly from the FindMyStyle brand PDFs:
/// - Deep Plum: #3B1E4A (`Final app icon (F + scissors).pdf` & `Final logo.pdf`)
/// - Warm Cream: #FAF5EF (`Final app icon (F + scissors).pdf`)
/// - Terracotta / Rose Gold (logo on light): #B76F60 (`Final logo.pdf`)
/// - Dusty Terracotta (icon on dark): #C98B7C (`Final app icon (F + scissors).pdf`)
class AppColors {
  // Brand & dark salon surfaces (Splash, Login, Drawer, Brand headers)
  static const darkBg = Color(0xFF3B1E4A);
  static const darkCard = Color(0xFF4A285C);
  static const darkLine = Color(0xFF5D3670);
  static const darkText = Color(0xFFFAF5EF);
  static const darkMuted = Color(0xFFD2C1DA);

  // Primary accent (FindMyStyle Deep Plum)
  static const primary = Color(0xFF3B1E4A);
  static const primaryDark = Color(0xFF2B1437);
  static const primaryLight = Color(0xFFC98B7C);
  static const primarySoft = Color(0xFFF3ECF7);
  static const primaryBorder = Color(0xFFE1D2E9);

  // Warm brand rose-terracotta accent (from scissors & comb in PDFs)
  static const gold = Color(0xFFB76F60);
  static const goldLight = Color(0xFFC98B7C);
  static const goldSoft = Color(0xFFF8EFEA);
  static const goldBorder = Color(0xFFEBD1C7);

  // Exact brand surface constant
  static const cream = Color(0xFFFAF5EF);

  // Neutrals tuned warmly to #FAF5EF and #3B1E4A
  static const bg = Color(0xFFFAF5EF);
  static const card = Color(0xFFFFFFFF);
  static const field = Color(0xFFF4EDE5);
  static const hover = Color(0xFFF6F0E9);
  static const line = Color(0xFFE8DDD1);
  static const lineSoft = Color(0xFFF1E9DF);
  static const ink = Color(0xFF24142E);
  static const ink2 = Color(0xFF43314D);
  static const muted = Color(0xFF6E5E76);
  static const faint = Color(0xFF9B8CA2);

  // Status semantics
  static const ok = Color(0xFF16865B);
  static const okSoft = Color(0xFFEAF6F0);
  static const okBorder = Color(0xFFCFEBDD);

  static const teal = Color(0xFF2B8A9E);
  static const tealSoft = Color(0xFFE8F4F6);

  static const warn = Color(0xFFB76F60);
  static const warnSoft = Color(0xFFF8EFEA);

  static const danger = Color(0xFFC8423F);
  static const dangerSoft = Color(0xFFFCEEEE);
  static const dangerBorder = Color(0xFFF6D3D2);

  static const violet = Color(0xFF6D4C8A);
  static const violetSoft = Color(0xFFF3ECF7);

  // Staff palette
  static const List<Color> staffPalette = [
    Color(0xFF3B1E4A),
    Color(0xFFB76F60),
    Color(0xFF2B9488),
    Color(0xFF7D58A8),
    Color(0xFFC98B7C),
    Color(0xFF3F8FC4),
    Color(0xFF9E4E45),
    Color(0xFF5E8C3A),
    Color(0xFFA0569E),
    Color(0xFF5C4B6B),
  ];

  // Calm plum & warm neutral client avatar tints
  static const List<Color> clientHues = [
    Color(0xFF4E3061),
    Color(0xFF6C4A7E),
    Color(0xFF8C5B52),
    Color(0xFF7A6A8F),
    Color(0xFF9B6A5E),
    Color(0xFF5F7D6A),
    Color(0xFF6E5873),
  ];

  static Color clientColor(String name) {
    var hash = 0;
    for (final c in name.codeUnits) {
      hash = ((hash << 5) - hash) + c;
    }
    return clientHues[hash.abs() % clientHues.length];
  }
}

class AppTheme {
  static const fontFamily = 'PlusJakartaSans';

  static TextTheme get _textTheme {
    const base = TextTheme(
      displayLarge: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -0.8, height: 1.15),
      displayMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.6, height: 1.18),
      displaySmall: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.5, height: 1.2),
      headlineLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.4, height: 1.22),
      headlineMedium: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, letterSpacing: -0.3, height: 1.25),
      headlineSmall: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -0.2, height: 1.28),
      titleLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: -0.2, height: 1.3),
      titleMedium: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, letterSpacing: -0.1, height: 1.35),
      titleSmall: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 0.0, height: 1.35),
      bodyLarge: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500, letterSpacing: -0.05, height: 1.42),
      bodyMedium: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w400, letterSpacing: 0.0, height: 1.42),
      bodySmall: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, letterSpacing: 0.05, height: 1.4),
      labelLarge: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, letterSpacing: 0.05, height: 1.2),
      labelMedium: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.1, height: 1.2),
      labelSmall: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, letterSpacing: 0.25, height: 1.2),
    );
    return base.apply(
      fontFamily: fontFamily,
      bodyColor: AppColors.ink,
      displayColor: AppColors.ink,
    );
  }

  static ThemeData get light {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
      primary: AppColors.primary,
      onPrimary: Colors.white,
      surface: AppColors.card,
      onSurface: AppColors.ink,
      error: AppColors.danger,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      textTheme: _textTheme,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.bg,
      splashFactory: InkSparkle.splashFactory,
      dividerTheme: const DividerThemeData(
        color: AppColors.lineSoft,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.darkBg,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: fontFamily,
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.primary : AppColors.muted,
          );
        }),
      ),
      cardTheme: CardThemeData(
        color: AppColors.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.line),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.field,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: const TextStyle(fontFamily: fontFamily, color: AppColors.faint, fontSize: 13.5),
        labelStyle: const TextStyle(fontFamily: fontFamily, color: AppColors.muted, fontSize: 13.5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.transparent),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.lineSoft),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.05,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          side: const BorderSide(color: AppColors.line),
          backgroundColor: AppColors.card,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      dialogTheme: const DialogThemeData(
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: AppColors.ink,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
        contentTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: AppColors.ink2,
          fontSize: 13.5,
          height: 1.45,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.darkBg,
        contentTextStyle: const TextStyle(
          fontFamily: fontFamily,
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}