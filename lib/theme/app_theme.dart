import 'package:flutter/material.dart';

import '../models/tugas.dart';

class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.canvas,
    required this.card,
    required this.nav,
    required this.line,
    required this.text,
    required this.muted,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.track,
    required this.chip,
    required this.control,
    required this.dark,
  });

  final Color canvas;
  final Color card;
  final Color nav;
  final Color line;
  final Color text;
  final Color muted;
  final Color accent;
  final Color onAccent;
  final Color accentSoft;
  final Color track;
  final Color chip;
  final Color control;
  final bool dark;

  static const darkColors = AppColors(
    canvas: Color(0xFF101218),
    card: Color(0xFF1D212C),
    nav: Color(0xFF161A24),
    line: Color(0xFF31384A),
    text: Color(0xFFECF1FC),
    muted: Color(0xFFACB6CD),
    accent: Color(0xFF194BBF),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFFA3BEFF),
    track: Color(0x4D7884A0),
    chip: Color(0xFF31384A),
    control: Color(0xFF262B38),
    dark: true,
  );

  static const lightColors = AppColors(
    canvas: Color(0xFFFFFFFF),
    card: Color(0xFFF1F4FA),
    nav: Color(0xFFFFFFFF),
    line: Color(0xFFD5DCE8),
    text: Color(0xFF14233D),
    muted: Color(0xFF4B5B72),
    accent: Color(0xFF194BBF),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFF194BBF),
    track: Color(0xFFD5DCE8),
    chip: Color(0xFFE6ECF7),
    control: Color(0xFFE6ECF7),
    dark: false,
  );

  (Color, Color) priorityColors(Prioritas prioritas) {
    return switch (prioritas) {
      Prioritas.tinggi => dark
          ? (const Color(0xFF64303B), const Color(0xFFFFE3E6))
          : (const Color(0xFFF8D7DC), const Color(0xFF8A2433)),
      Prioritas.sedang => dark
          ? (const Color(0xFF624A2C), const Color(0xFFFFF0D4))
          : (const Color(0xFFF8E7C8), const Color(0xFF8A5A12)),
      Prioritas.rendah => dark
          ? (const Color(0xFF1E3A32), const Color(0xFFD4F5E4))
          : (const Color(0xFFD9F3E6), const Color(0xFF1C6B45)),
    };
  }

  @override
  AppColors copyWith({
    Color? canvas,
    Color? card,
    Color? nav,
    Color? line,
    Color? text,
    Color? muted,
    Color? accent,
    Color? onAccent,
    Color? accentSoft,
    Color? track,
    Color? chip,
    Color? control,
    bool? dark,
  }) {
    return AppColors(
      canvas: canvas ?? this.canvas,
      card: card ?? this.card,
      nav: nav ?? this.nav,
      line: line ?? this.line,
      text: text ?? this.text,
      muted: muted ?? this.muted,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      accentSoft: accentSoft ?? this.accentSoft,
      track: track ?? this.track,
      chip: chip ?? this.chip,
      control: control ?? this.control,
      dark: dark ?? this.dark,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) {
      return this;
    }
    return AppColors(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      card: Color.lerp(card, other.card, t)!,
      nav: Color.lerp(nav, other.nav, t)!,
      line: Color.lerp(line, other.line, t)!,
      text: Color.lerp(text, other.text, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      track: Color.lerp(track, other.track, t)!,
      chip: Color.lerp(chip, other.chip, t)!,
      control: Color.lerp(control, other.control, t)!,
      dark: t < 0.5 ? dark : other.dark,
    );
  }
}

extension AppColorsContext on BuildContext {
  AppColors get colors =>
      Theme.of(this).extension<AppColors>() ?? AppColors.darkColors;
}

class AppTheme {
  static ThemeData dark() => _theme(AppColors.darkColors, Brightness.dark);

  static ThemeData light() => _theme(AppColors.lightColors, Brightness.light);

  static ThemeData _theme(AppColors colors, Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: colors.accent,
      brightness: brightness,
      surface: colors.canvas,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: colors.canvas,
      colorScheme: scheme.copyWith(
        primary: colors.accent,
        onPrimary: colors.onAccent,
        surface: colors.canvas,
        onSurface: colors.text,
      ),
      textTheme: ThemeData(brightness: brightness).textTheme.apply(
        bodyColor: colors.text,
        displayColor: colors.text,
        fontFamily: 'Segoe UI',
      ),
      fontFamily: 'Segoe UI',
      extensions: [colors],
    );
  }
}
