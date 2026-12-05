import 'package:flutter/material.dart';

/// Палитра и темы ФинХелл: спокойный зелёный, тёплый белый, почти чёрный.
class SberColors {
  static const green = Color(0xFF1FA34A);
  static const greenBright = Color(0xFF4BD16F);
  static const greenDark = Color(0xFF137A34);
  static const greenDeep = Color(0xFF084A1E);
  static const greenSoft = Color(0xFFE8F6EC);
  static const black = Color(0xFF0A0F0B);
  static const ink = Color(0xFF10231A);
  static const muted = Color(0xFF66776B);
  static const line = Color(0xFFE2EAE4);
  static const surface = Color(0xFFFFFFFF);
  static const background = Color(0xFFF5F8F5);
  static const amber = Color(0xFFE9A321);
  static const red = Color(0xFFD94B4B);
  static const blue = Color(0xFF4C7FD6);
  static const violet = Color(0xFF8266D8);
  static const brown = Color(0xFFB0784F);
}

class SberTheme {
  static const String fontFamily = 'Manrope';

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: SberColors.green,
      brightness: Brightness.light,
    ).copyWith(
      primary: SberColors.green,
      onPrimary: Colors.white,
      primaryContainer: SberColors.greenSoft,
      onPrimaryContainer: SberColors.greenDeep,
      secondary: SberColors.greenDark,
      onSecondary: Colors.white,
      secondaryContainer: const Color(0xFFDDF3E3),
      onSecondaryContainer: SberColors.greenDeep,
      error: SberColors.red,
      surface: SberColors.surface,
      onSurface: SberColors.ink,
      onSurfaceVariant: SberColors.muted,
      outline: const Color(0xFFC6D4C9),
      outlineVariant: SberColors.line,
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: const Color(0xFFF8FBF8),
      surfaceContainer: const Color(0xFFF2F7F3),
      surfaceContainerHigh: const Color(0xFFEDF3EE),
      surfaceContainerHighest: const Color(0xFFE8F0EA),
    );
    return _base(
      scheme: scheme,
      background: SberColors.background,
      onBackground: SberColors.ink,
      dark: false,
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: SberColors.green,
      brightness: Brightness.dark,
    ).copyWith(
      primary: SberColors.greenBright,
      onPrimary: const Color(0xFF05250F),
      primaryContainer: const Color(0xFF133A20),
      onPrimaryContainer: const Color(0xFFCFF5D9),
      secondary: const Color(0xFF7EDB96),
      onSecondary: const Color(0xFF06250F),
      error: const Color(0xFFFF8B8B),
      surface: const Color(0xFF121A15),
      onSurface: const Color(0xFFEFF6F1),
      onSurfaceVariant: const Color(0xFFA3B5A7),
      outline: const Color(0xFF45594A),
      outlineVariant: const Color(0xFF2A382E),
      surfaceContainerLowest: const Color(0xFF0B100D),
      surfaceContainerLow: const Color(0xFF101812),
      surfaceContainer: const Color(0xFF151F18),
      surfaceContainerHigh: const Color(0xFF1A261D),
      surfaceContainerHighest: const Color(0xFF213024),
    );
    return _base(
      scheme: scheme,
      background: const Color(0xFF0A0E0B),
      onBackground: const Color(0xFFEFF6F1),
      dark: true,
    );
  }

  static ThemeData _base({
    required ColorScheme scheme,
    required Color background,
    required Color onBackground,
    required bool dark,
  }) {
    final textTheme = _textTheme(onBackground, scheme.onSurfaceVariant);
    final surfaceMuted = dark
        ? const Color(0xFF19241C)
        : const Color(0xFFF2F7F3);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      fontFamily: fontFamily,
      textTheme: textTheme,
      visualDensity: VisualDensity.standard,
      splashFactory: InkRipple.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 20,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontSize: 17,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
        iconTheme: IconThemeData(color: scheme.onSurface, size: 22),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surface,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: dark ? 0.9 : 0.8),
          ),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceMuted,
        isDense: false,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 15,
        ),
        labelStyle: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: scheme.onSurfaceVariant,
        ),
        floatingLabelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: scheme.primary,
        ),
        hintStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: scheme.onSurfaceVariant.withValues(alpha: 0.8),
        ),
        helperStyle: TextStyle(
          fontSize: 10.5,
          height: 1.3,
          color: scheme.onSurfaceVariant,
        ),
        errorStyle: TextStyle(
          fontSize: 10.5,
          height: 1.3,
          color: scheme.error,
        ),
        prefixIconColor: scheme.onSurfaceVariant,
        suffixIconColor: scheme.onSurfaceVariant,
        suffixStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: scheme.onSurfaceVariant,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: dark ? 0.8 : 0.9),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.error.withValues(alpha: 0.7)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.error, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(46),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          side: BorderSide(color: scheme.outlineVariant),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 70,
        elevation: 0,
        backgroundColor: scheme.surface,
        indicatorColor: dark
            ? scheme.primary.withValues(alpha: 0.2)
            : SberColors.greenSoft,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: fontFamily,
            fontSize: 10.5,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 23,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
          side: BorderSide.none,
        ),
        labelStyle: const TextStyle(
          fontFamily: fontFamily,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
        side: BorderSide.none,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: scheme.surface,
        modalBarrierColor: Colors.black.withValues(alpha: 0.5),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        showDragHandle: true,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
        contentTextStyle: textTheme.bodyMedium,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark ? const Color(0xFF243229) : SberColors.ink,
        contentTextStyle: const TextStyle(
          fontFamily: fontFamily,
          color: Colors.white,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        textStyle: textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      expansionTileTheme: ExpansionTileThemeData(
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.zero,
        iconColor: scheme.onSurfaceVariant,
        collapsedIconColor: scheme.onSurfaceVariant,
        textColor: scheme.onSurface,
        collapsedTextColor: scheme.onSurface,
        shape: const Border(),
        collapsedShape: const Border(),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: scheme.onSurfaceVariant,
        textColor: scheme.onSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 4,
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF2C3B31) : SberColors.ink,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: const TextStyle(
          fontFamily: fontFamily,
          fontSize: 11,
          color: Colors.white,
        ),
      ),
    );
  }

  static TextTheme _textTheme(Color primary, Color muted) {
    TextStyle style(
      double size,
      FontWeight weight, {
      double height = 1.3,
      double spacing = 0,
      Color? color,
    }) {
      return TextStyle(
        fontFamily: fontFamily,
        fontSize: size,
        height: height,
        letterSpacing: spacing,
        fontWeight: weight,
        color: color ?? primary,
      );
    }

    return TextTheme(
      displayLarge: style(40, FontWeight.w800, height: 1.05, spacing: -1.4),
      displayMedium: style(34, FontWeight.w800, height: 1.08, spacing: -1.0),
      displaySmall: style(30, FontWeight.w800, height: 1.12, spacing: -0.8),
      headlineLarge: style(26, FontWeight.w800, height: 1.15, spacing: -0.6),
      headlineMedium: style(22, FontWeight.w800, height: 1.2, spacing: -0.4),
      headlineSmall: style(20, FontWeight.w800, height: 1.2, spacing: -0.3),
      titleLarge: style(17, FontWeight.w800, height: 1.25, spacing: -0.2),
      titleMedium: style(15, FontWeight.w700, height: 1.3),
      titleSmall: style(13, FontWeight.w700, height: 1.3),
      bodyLarge: style(15, FontWeight.w500, height: 1.5),
      bodyMedium: style(13.5, FontWeight.w500, height: 1.45),
      bodySmall: style(12, FontWeight.w500, height: 1.4, color: muted),
      labelLarge: style(13.5, FontWeight.w800, height: 1.2),
      labelMedium: style(11.5, FontWeight.w700, height: 1.2),
      labelSmall: style(10, FontWeight.w800, height: 1.2, spacing: 0.7),
    );
  }
}
