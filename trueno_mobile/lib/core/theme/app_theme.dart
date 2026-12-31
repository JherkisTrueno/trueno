import 'package:material_ui/material_ui.dart';

/// Tema de la aplicación Trueno Motors.
///
/// Paleta refinada: verde Trueno como acento, superficies oscuras con profundidad,
/// y colores semánticos para KPIs y estados.
class AppTheme {
  AppTheme._();

  // === Colores de marca ===
  /// Verde Trueno (acento principal, más profesional que el neón original)
  static const Color brandPrimary = Color(0xFF22C55E);
  static const Color brandPrimaryDark = Color(0xFF16A34A);
  static const Color brandAccent = Color(0xFF39E62A); // verde neón para detalles puntuales

  // === Superficies (dark theme con profundidad) ===
  static const Color surfaceDark = Color(0xFF0F1419); // fondo principal
  static const Color surfaceElevated = Color(0xFF1A2027); // cards, appbar
  static const Color surfaceContainer = Color(0xFF232B35); // inputs, chips
  static const Color borderSubtle = Color(0xFF2A3441);

  // === Texto ===
  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);

  // === Colores semánticos ===
  static const Color success = Color(0xFF22C55E);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);
  static const Color info = Color(0xFF38BDF8);
  static const Color purple = Color(0xFFA78BFA);

  static ThemeData get appTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: brandPrimary,
        onPrimary: Color(0xFF052E16),
        primaryContainer: brandPrimaryDark,
        onPrimaryContainer: Color(0xFFFFFFFF),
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
        foregroundColor: textPrimary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: textPrimary, fontSize: 16),
        bodyMedium: TextStyle(color: textSecondary, fontSize: 14),
        titleLarge: TextStyle(
          color: textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w800,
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
          foregroundColor: const Color(0xFF052E16),
          elevation: 0,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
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
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: borderSubtle),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(10)),
        ),
      ),
    );
  }
}
