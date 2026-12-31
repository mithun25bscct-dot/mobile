import 'package:material_ui/material_ui.dart';

/// Material 3 tactical night-watch theme for Offline Community Patrol.
///
/// Default palette:
/// - Primary: Dark Navy (`#0B1F3A`)
/// - Background: Black (`#05070B`)
/// - Accent / Action: Electric Blue (`#2979FF`)
/// - Secondary: Cyan (`#00E5FF`)
/// - Card surface: Dark Blue-Grey (`#121C2A`)
/// - Text: White (`#FFFFFF`) & Light Grey (`#B8C4D4`)
abstract final class AppTheme {
  static const Color navyPrimary = Color(0xFF0B1F3A);
  static const Color blackBackground = Color(0xFF05070B);
  static const Color electricBlue = Color(0xFF2979FF);
  static const Color cyanSecondary = Color(0xFF00E5FF);
  static const Color cardBlueGrey = Color(0xFF121C2A);
  static const Color cardBorder = Color(0xFF1E2E44);
  static const Color textWhite = Color(0xFFFFFFFF);
  static const Color textLightGrey = Color(0xFFB8C4D4);

  // Backwards-friendly alias
  static const Color seed = electricBlue;

  static const Color onlineColor = Color(0xFF00E676);
  static const Color offlineColor = Color(0xFFFFB300);
  static const Color warningColor = Color(0xFFFF9100);
  static const Color dangerColor = Color(0xFFFF5252);

  static ThemeData get dark {
    final scheme = const ColorScheme.dark(
      primary: electricBlue,
      onPrimary: textWhite,
      primaryContainer: navyPrimary,
      onPrimaryContainer: textWhite,
      secondary: cyanSecondary,
      onSecondary: blackBackground,
      secondaryContainer: Color(0xFF0D2E3A),
      onSecondaryContainer: cyanSecondary,
      surface: cardBlueGrey,
      onSurface: textWhite,
      onSurfaceVariant: textLightGrey,
      outline: cardBorder,
      outlineVariant: Color(0xFF192638),
      error: dangerColor,
      onError: textWhite,
      surfaceContainerLowest: blackBackground,
      surfaceContainerLow: Color(0xFF0B111A),
      surfaceContainer: cardBlueGrey,
      surfaceContainerHigh: Color(0xFF182536),
      surfaceContainerHighest: Color(0xFF1F3046),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: blackBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: navyPrimary,
        foregroundColor: textWhite,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: const CardThemeData(
        color: cardBlueGrey,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
          side: BorderSide(color: cardBorder, width: 1),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: navyPrimary,
        indicatorColor: electricBlue.withValues(alpha: 0.25),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: cyanSecondary);
          }
          return const IconThemeData(color: textLightGrey);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(color: textWhite, fontSize: 12, fontWeight: FontWeight.w600);
          }
          return const TextStyle(color: textLightGrey, fontSize: 12);
        }),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: electricBlue,
          foregroundColor: textWhite,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: electricBlue,
          foregroundColor: textWhite,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF0E1724),
        labelStyle: const TextStyle(color: textLightGrey),
        hintStyle: const TextStyle(color: Color(0xFF7D8DA3)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: cyanSecondary, width: 1.5),
        ),
      ),
      dividerTheme: const DividerThemeData(color: cardBorder, thickness: 1),
    );
  }

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: electricBlue,
      brightness: Brightness.light,
      primary: navyPrimary,
      secondary: const Color(0xFF0097A7),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFFF2F5F9),
      cardTheme: const CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
