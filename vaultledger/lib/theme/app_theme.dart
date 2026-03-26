import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Color(0xFF1B1B2F);
  static const Color secondary = Color(0xFF0F3460);
  static const Color accent = Color(0xFFE94560);
  static const Color gold = Color(0xFFFFD700);
  static const Color incomeGreen = Color(0xFF00E676);
  static const Color expenseRed = Color(0xFFFF5252);
  static const Color glassBackground = Color(0x331B1B2F);
  static const Color glassBorder = Color(0x55FFFFFF);
  static const Color surfaceDark = Color(0xFF162447);
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xAAFFFFFF);
  static const Color budgetAmber = Color(0xFFFFAB00);
}

class AppGradients {
  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFF1B1B2F),
      Color(0xFF0F3460),
      Color(0xFF1B1B2F),
    ],
  );

  static const LinearGradient glassGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0x22FFFFFF),
      Color(0x0AFFFFFF),
    ],
  );
}

class AppTextStyles {
  static const TextStyle heroAmount = TextStyle(
    color: AppColors.gold,
    fontSize: 48,
    fontWeight: FontWeight.w700,
    letterSpacing: 2.0,
  );

  static const TextStyle sheetAmount = TextStyle(
    color: AppColors.gold,
    fontSize: 36,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.5,
  );

  static const TextStyle sectionTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 18,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle bodyText = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 14,
    fontWeight: FontWeight.w400,
  );

  static const TextStyle chipLabel = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 12,
    fontWeight: FontWeight.w500,
  );

  static const TextStyle goldLabel = TextStyle(
    color: AppColors.gold,
    fontSize: 16,
    fontWeight: FontWeight.w600,
  );
}

class AppDecorations {
  static BoxDecoration glassBox({
    double borderRadius = 16.0,
  }) {
    return BoxDecoration(
      gradient: AppGradients.glassGradient,
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(
        color: AppColors.glassBorder,
        width: 1.0,
      ),
    );
  }
}

class AppTheme {
  static ThemeData darkTheme() {
    return ThemeData(
      useMaterial3: false,
      brightness: Brightness.dark,
      primaryColor: AppColors.primary,
      scaffoldBackgroundColor: AppColors.primary,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.accent,
        secondary: AppColors.secondary,
        surface: AppColors.surfaceDark,
        background: AppColors.primary,
        error: AppColors.expenseRed,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: Colors.white,
        onBackground: Colors.white,
        onError: Colors.white,
      ),
      cardTheme: CardThemeData(
        color: AppColors.glassBackground,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.glassBorder, width: 1),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.white,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.transparent,
        selectedItemColor: AppColors.gold,
        unselectedItemColor: AppColors.textSecondary,
        type: BottomNavigationBarType.fixed,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      textTheme: const TextTheme(
        headlineLarge: TextStyle(color: AppColors.textPrimary, fontSize: 32, fontWeight: FontWeight.w700),
        headlineMedium: TextStyle(color: AppColors.textPrimary, fontSize: 24, fontWeight: FontWeight.w600),
        bodyLarge: TextStyle(color: AppColors.textPrimary, fontSize: 16),
        bodyMedium: TextStyle(color: AppColors.textSecondary, fontSize: 14),
        labelLarge: TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w500),
      ),
    );
  }
}
