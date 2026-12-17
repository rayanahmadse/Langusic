import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Colours from the Langusic design canvas.
class LColors {
  static const violet = Color(0xFF5B3FD9);
  static const violetTint = Color(0xFFEDE9FF);
  static const violetText = Color(0xFF4B32C3);
  static const coral = Color(0xFFFF7A45);
  static const ink = Color(0xFF17142B);
  static const ground = Color(0xFFF6F5FB);
  static const surface = Color(0xFFFFFFFF);
  static const muted = Color(0xFF57536E);
  static const faded = Color(0xFF6F6B87);
  static const border = Color(0xFFDDDAEA);
  static const correct = Color(0xFF17663E);
  static const correctBg = Color(0xFFE3F5EA);
  static const wrong = Color(0xFFB42D26);
  static const wrongBg = Color(0xFFFDE7E5);
  static const coralText = Color(0xFFA8401A);
  static const coralBg = Color(0xFFFFEDE4);
}

ThemeData buildTheme({bool useGoogleFonts = true}) {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: LColors.violet, primary: LColors.violet, surface: LColors.surface),
    scaffoldBackgroundColor: LColors.ground,
  );
  final body = useGoogleFonts ? GoogleFonts.interTextTheme(base.textTheme) : base.textTheme;
  final text = body
      .copyWith(
        headlineMedium: _heading(body.headlineMedium, useGoogleFonts, 28),
        headlineSmall: _heading(body.headlineSmall, useGoogleFonts, 22),
        titleLarge: _heading(body.titleLarge, useGoogleFonts, 20),
      )
      .apply(bodyColor: LColors.ink, displayColor: LColors.ink);

  final radius = BorderRadius.circular(14);
  return base.copyWith(
    textTheme: text,
    appBarTheme: const AppBarTheme(backgroundColor: LColors.ground, foregroundColor: LColors.ink, elevation: 0, centerTitle: false),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: LColors.violet,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: LColors.ink,
        minimumSize: const Size.fromHeight(52),
        side: const BorderSide(color: LColors.border, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: LColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: LColors.border, width: 1.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: LColors.border, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: LColors.violet, width: 2),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

TextStyle? _heading(TextStyle? s, bool google, double size) {
  final style = (s ?? const TextStyle()).copyWith(fontSize: size, fontWeight: FontWeight.w700, letterSpacing: -0.2);
  return google ? GoogleFonts.spaceGrotesk(textStyle: style) : style;
}
