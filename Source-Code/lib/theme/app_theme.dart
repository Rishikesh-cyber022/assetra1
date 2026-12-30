import 'package:material_ui/material_ui.dart';

/// Centralized Assetra palette tokens: Forest Green, Sage, Warm Ivory & Gold.
abstract final class AppColors {
  // Primary Botanical Forest Greens
  static const forestDeep = Color(0xFF173326);
  static const forest = Color(0xFF1F4534);
  static const forestSoft = Color(0xFF2D5B46);

  // Secondary Sage Tones
  static const sage = Color(0xFF7D9A82);
  static const sageMuted = Color(0xFFA5BAA8);
  static const sageTint = Color(0xFFE7EFE8);

  // Warm Ivory & Cream Surfaces
  static const ivory = Color(0xFFFAF6EE);
  static const ivoryCard = Color(0xFFFFFDF8);
  static const ivoryRecessed = Color(0xFFF2ECE0);

  // Brushed Gold Accents
  static const gold = Color(0xFFC69C43);
  static const goldBright = Color(0xFFE2C174);
  static const goldDeep = Color(0xFF967022);
  static const goldTint = Color(0xFFF7EED8);
  static const goldBorder = Color(0x66C69C43);

  // Typography & Structural Hairlines
  static const ink = Color(0xFF16261E);
  static const inkMuted = Color(0xFF53635A);
  static const inkSubtle = Color(0xFF818E86);
  static const hairline = Color(0xFFE4DDD0);

  // Semantic Accents
  static const roseHeart = Color(0xFFB95A4B);
}

/// Consistent spacing constants across all screens.
abstract final class AppSpacing {
  static const double xs = 6;
  static const double sm = 10;
  static const double md = 16;
  static const double lg = 22;
  static const double xl = 28;
}

/// Consistent corner radii across cards, inputs, and badges.
abstract final class AppRadii {
  static const double chip = 12;
  static const double input = 16;
  static const double card = 22;
  static const double hero = 26;
  static const double pill = 999;
}

/// Subtle warm botanical card shadows.
abstract final class AppShadows {
  static const List<BoxShadow> card = [
    BoxShadow(
      color: Color(0x0C173326),
      blurRadius: 18,
      offset: Offset(0, 6),
    ),
  ];

  static const List<BoxShadow> hero = [
    BoxShadow(
      color: Color(0x18173326),
      blurRadius: 24,
      offset: Offset(0, 10),
    ),
  ];
}

/// Application theme builder preserving light Material 3 consistency.
abstract final class AppTheme {
  static ThemeData get light {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.forest,
      onPrimary: AppColors.ivoryCard,
      primaryContainer: AppColors.sageTint,
      onPrimaryContainer: AppColors.forestDeep,
      secondary: AppColors.gold,
      onSecondary: AppColors.forestDeep,
      secondaryContainer: AppColors.goldTint,
      onSecondaryContainer: AppColors.forestDeep,
      tertiary: AppColors.sage,
      onTertiary: AppColors.ivoryCard,
      tertiaryContainer: AppColors.sageTint,
      onTertiaryContainer: AppColors.forestDeep,
      error: AppColors.roseHeart,
      onError: AppColors.ivoryCard,
      surface: AppColors.ivoryCard,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.inkMuted,
      outline: AppColors.hairline,
      outlineVariant: Color(0xFFECE5D8),
      shadow: Color(0x1A173326),
      scrim: Color(0x6616261E),
      inverseSurface: AppColors.forestDeep,
      onInverseSurface: AppColors.ivory,
      inversePrimary: AppColors.goldBright,
    );

    const baseText = TextTheme(
      headlineMedium: TextStyle(
        color: AppColors.forestDeep,
        fontSize: 26,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        height: 1.2,
      ),
      headlineSmall: TextStyle(
        color: AppColors.forestDeep,
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        height: 1.25,
      ),
      titleLarge: TextStyle(
        color: AppColors.ink,
        fontSize: 19,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
      titleMedium: TextStyle(
        color: AppColors.ink,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
      ),
      bodyLarge: TextStyle(
        color: AppColors.ink,
        fontSize: 15,
        height: 1.45,
      ),
      bodyMedium: TextStyle(
        color: AppColors.inkMuted,
        fontSize: 14,
        height: 1.45,
      ),
      bodySmall: TextStyle(
        color: AppColors.inkMuted,
        fontSize: 12.5,
        height: 1.35,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
      ),
      labelMedium: TextStyle(
        color: AppColors.inkMuted,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.3,
      ),
      labelSmall: TextStyle(
        color: AppColors.inkSubtle,
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.ivory,
      textTheme: baseText,
      dividerColor: AppColors.hairline,
      dividerTheme: const DividerThemeData(
        color: AppColors.hairline,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.ivory,
        foregroundColor: AppColors.forestDeep,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: AppSpacing.md,
        titleTextStyle: TextStyle(
          color: AppColors.forestDeep,
          fontSize: 24,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.ivoryCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
          side: const BorderSide(color: AppColors.hairline, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.ivoryRecessed,
        hintStyle: const TextStyle(color: AppColors.inkSubtle, fontSize: 14),
        labelStyle: const TextStyle(color: AppColors.inkMuted),
        prefixIconColor: AppColors.forestSoft,
        suffixIconColor: AppColors.inkMuted,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
          borderSide: const BorderSide(color: AppColors.hairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
          borderSide: const BorderSide(color: AppColors.hairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
          borderSide: const BorderSide(color: AppColors.gold, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
          borderSide: const BorderSide(color: AppColors.roseHeart, width: 1.3),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.ivoryCard,
        selectedColor: AppColors.forest,
        secondarySelectedColor: AppColors.forest,
        disabledColor: AppColors.ivoryRecessed,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        side: const BorderSide(color: AppColors.hairline),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.pill),
        ),
        labelStyle: const TextStyle(
          color: AppColors.ink,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: const TextStyle(
          color: AppColors.ivoryCard,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.forest,
          foregroundColor: AppColors.ivoryCard,
          disabledBackgroundColor: AppColors.sageMuted.withValues(alpha: 0.45),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.input),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.15,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.forest,
          backgroundColor: AppColors.ivoryCard,
          side: const BorderSide(color: AppColors.goldBorder, width: 1.2),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.pill),
          ),
          textStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.forest,
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return AppColors.forest;
            }
            return AppColors.ivoryCard;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return AppColors.ivoryCard;
            }
            return AppColors.inkMuted;
          }),
          side: WidgetStateProperty.all(
            const BorderSide(color: AppColors.hairline),
          ),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.input),
            ),
          ),
          textStyle: WidgetStateProperty.all(
            const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.ivoryCard;
          }
          return AppColors.inkSubtle;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.forest;
          }
          return AppColors.ivoryRecessed;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.gold;
          }
          return AppColors.hairline;
        }),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: AppColors.forest,
        inactiveTrackColor: AppColors.sageTint,
        thumbColor: AppColors.gold,
        overlayColor: AppColors.gold.withValues(alpha: 0.16),
        trackHeight: 5,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.ivoryCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.hero),
          side: const BorderSide(color: AppColors.hairline),
        ),
        titleTextStyle: const TextStyle(
          color: AppColors.forestDeep,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.forestDeep,
        contentTextStyle: const TextStyle(
          color: AppColors.ivoryCard,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
          side: const BorderSide(color: AppColors.goldBorder),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        backgroundColor: AppColors.ivoryCard,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.sageTint,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? AppColors.forestDeep : AppColors.inkSubtle,
            size: 23,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            letterSpacing: 0.2,
            color: selected ? AppColors.forestDeep : AppColors.inkMuted,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          );
        }),
      ),
    );
  }
}
