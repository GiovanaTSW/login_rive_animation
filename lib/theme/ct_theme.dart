import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colores de marca Click & Tap.
class CT {
  static const ink = Color(0xFF161E38);
  static const sketch = Color(0xFF275EA1);
  static const primary = Color(0xFF4767DB);
  static const indigo = Color(0xFF3A3A7B);
  static const periwinkle = Color(0xFFA3B1E4);
  static const mist = Color(0xFFD9DADE);
  static const cloud = Color(0xFFF6F7FB);
}

/// Colores que cambian entre claro y oscuro: `context.ct`.
class CTColors extends ThemeExtension<CTColors> {
  const CTColors({
    required this.surface,
    required this.border,
    required this.muted,
    required this.accent,
    required this.header,
    required this.soft,
    required this.sketch,
    required this.success,
    required this.warning,
    required this.danger,
  });

  final Color surface, border, muted, accent, header, soft, sketch, success, warning, danger;

  static const light = CTColors(
    surface: Colors.white,
    border: CT.mist,
    muted: Color(0xFF565E7D),
    accent: Color(0xFF3552C4),
    header: CT.ink,
    soft: Color(0xFFE9ECF9),
    sketch: CT.sketch,
    success: Color(0xFF17734A),
    warning: Color(0xFFB45309),
    danger: Color(0xFFB3261E),
  );

  static const dark = CTColors(
    surface: CT.ink,
    border: Color(0xFF2A3761),
    muted: CT.periwinkle,
    accent: Color(0xFFA9BAFF),
    header: Color(0xFF1F294A),
    soft: Color(0xFF232F57),
    sketch: CT.periwinkle,
    success: Color(0xFF6FD9A6),
    warning: Color(0xFFFFB86B),
    danger: Color(0xFFFFB4AB),
  );

  @override
  CTColors copyWith() => this;

  @override
  CTColors lerp(CTColors? other, double t) => t < .5 || other == null ? this : other;
}

extension CTContext on BuildContext {
  CTColors get ct => Theme.of(this).extension<CTColors>()!;
}

/// Radio "etiqueta": tres esquinas redondas y una cortada.
BorderRadius tagRadius([double r = 22]) => BorderRadius.only(
      topLeft: Radius.circular(r),
      topRight: Radius.circular(r),
      bottomLeft: Radius.circular(r),
      bottomRight: Radius.circular(r * .28),
    );

ThemeData ctTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final c = dark ? CTColors.dark : CTColors.light;
  final canvas = dark ? const Color(0xFF0E1428) : CT.cloud;
  final onSurface = dark ? CT.cloud : CT.ink;

  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: ColorScheme.fromSeed(
      seedColor: CT.primary,
      brightness: brightness,
    ).copyWith(
      primary: CT.primary,
      onPrimary: Colors.white,
      surface: c.surface,
      onSurface: onSurface,
      error: c.danger,
    ),
    scaffoldBackgroundColor: canvas,
    extensions: [c],
  );

  OutlineInputBorder outline(Color color, [double width = 1.5]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );

  return base.copyWith(
    textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme)
        .apply(bodyColor: onSurface, displayColor: onSurface),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.surface,
      hintStyle: TextStyle(color: c.muted),
      errorMaxLines: 3,
      enabledBorder: outline(c.border),
      border: outline(c.border),
      focusedBorder: outline(CT.primary, 2),
      errorBorder: outline(c.danger),
      focusedErrorBorder: outline(c.danger, 2),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(50),
        foregroundColor: c.accent,
        side: BorderSide(color: c.border, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: c.accent),
    ),
    chipTheme: base.chipTheme.copyWith(
      showCheckmark: false,
      backgroundColor: c.surface,
      selectedColor: onSurface,
      side: BorderSide(color: c.border),
      shape: const StadiumBorder(),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
