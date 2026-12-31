import 'package:material_ui/material_ui.dart';

/// Tema de la aplicación Trueno Motors.
///
/// Paleta unificada con la web (logo Trueno_nuevo):
/// Obsidiana profunda, plata cromada y verde eléctrico de alto contraste.
class AppTheme {
  AppTheme._();

  // === Colores de marca ===
  static const Color brandPrimary = Color(0xFF39E62A); // Verde eléctrico Trueno
  static const Color brandPrimaryDark = Color(0xFF1F9D24);
  static const Color brandAccent = Color(0xFF6BF25E); // Verde claro lectura/hover
  static const Color chrome = Color(0xFFE5EBE6); // Plata cromada del logo

  // === Superficies (obsidiana con profundidad) ===
  static const Color surfaceDark = Color(0xFF050705); // fondo principal
  static const Color surfaceElevated = Color(0xFF0C120D); // cards, appbar, navbar
  static const Color surfaceContainer = Color(0xFF121B14); // inputs, chips
  static const Color borderSubtle = Color(0xFF1E2E21);
  static const Color borderStrong = Color(0xFF2D4632);

  // === Texto ===
  static const Color textPrimary = Color(0xFFEEF3EF);
  static const Color textSecondary = Color(0xFF8EA392);
  static const Color textMuted = Color(0xFF667B6A);

  // === Colores semánticos ===
  static const Color success = Color(0xFF22C55E);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);
  static const Color info = Color(0xFF38BDF8);
  static const Color purple = Color(0xFF6BF25E); // unificado al verde de marca

  static ThemeData get appTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: brandPrimary,
        onPrimary: Color(0xFF061508),
        primaryContainer: brandPrimaryDark,
        onPrimaryContainer: Color(0xFFEEF3EF),
        secondary: info,
        onSecondary: Color(0xFF082F49),
        surface: surfaceDark,
        onSurface: textPrimary,
        surfaceContainer: surfaceContainer,
        surfaceContainerHigh: surfaceElevated,
        error: danger,
        onError: Color(0xFFFFFFFF),
        outline: borderSubtle,
      ),
      scaffoldBackgroundColor: surfaceDark,
      cardColor: surfaceElevated,
      dividerColor: borderSubtle,
      appBarTheme: const AppBarTheme(
        backgroundColor: surfaceElevated,
        foregroundColor: chrome,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: chrome,
          fontSize: 19,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surfaceElevated,
        indicatorColor: brandPrimary.withValues(alpha: 0.16),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: brandPrimary, size: 24);
          }
          return const IconThemeData(color: textSecondary, size: 23);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              color: brandAccent,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            );
          }
          return const TextStyle(
            color: textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          );
        }),
      ),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: textPrimary, fontSize: 16),
        bodyMedium: TextStyle(color: textSecondary, fontSize: 14),
        titleLarge: TextStyle(
          color: chrome,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
        titleMedium: TextStyle(
          color: textPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        labelLarge: TextStyle(
          color: textPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: brandPrimary,
          foregroundColor: const Color(0xFF061508),
          elevation: 0,
          textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          side: const BorderSide(color: borderStrong),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceContainer,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: brandPrimary, width: 1.5),
        ),
        labelStyle: const TextStyle(color: textSecondary),
        hintStyle: const TextStyle(color: textMuted),
      ),
      cardTheme: CardThemeData(
        color: surfaceElevated,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: borderSubtle),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: surfaceContainer,
        contentTextStyle: TextStyle(color: textPrimary, fontSize: 13),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(10)),
          side: BorderSide(color: borderStrong),
        ),
      ),
    );
  }
}
