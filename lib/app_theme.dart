import 'package:flutter/material.dart';

const _blue = Color(0xFF194BBF);

ThemeData appTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final background = dark ? const Color(0xFF101218) : Colors.white;
  final card = dark ? const Color(0xFF1D212C) : const Color(0xFFF1F4FA);
  final nav = dark ? const Color(0xFF161A24) : const Color(0xFFF9FBFF);
  final line = dark ? const Color(0xFF31384A) : const Color(0xFFD4DEEF);
  final text = dark ? const Color(0xFFECF1FC) : const Color(0xFF14233D);
  final muted = dark ? const Color(0xFFACB6CD) : const Color(0xFF4B5B72);
  final colors = ColorScheme.fromSeed(seedColor: _blue, brightness: brightness)
      .copyWith(
        surface: background,
        onSurface: text,
        onSurfaceVariant: muted,
        surfaceContainerLow: card,
        surfaceContainer: card,
        outlineVariant: line,
        primary: dark ? const Color(0xFFA3BEFF) : _blue,
        primaryContainer: dark
            ? const Color(0xFF293C70)
            : const Color(0xFFDCE7FF),
        onPrimaryContainer: text,
      );

  return ThemeData(
    fontFamily: 'Roboto',
    colorScheme: colors,
    scaffoldBackgroundColor: background,
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: text,
      centerTitle: true,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(
        fontFamily: 'Roboto',
        color: text,
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
    ),
    cardTheme: CardThemeData(
      color: card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: line),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: nav,
      height: 60,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Colors.transparent,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 21,
          color: states.contains(WidgetState.selected) ? colors.primary : muted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 11,
          color: states.contains(WidgetState.selected) ? colors.primary : muted,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
        ),
      ),
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: _blue,
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      backgroundColor: _blue,
      foregroundColor: Colors.white,
      shape: CircleBorder(),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
      floatingLabelBehavior: FloatingLabelBehavior.always,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: line),
      ),
    ),
  );
}

Duration motionDuration(BuildContext context, int milliseconds) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: milliseconds);

Route<T> appRoute<T>(BuildContext context, WidgetBuilder builder) =>
    PageRouteBuilder<T>(
      transitionDuration: motionDuration(context, 260),
      reverseTransitionDuration: motionDuration(context, 220),
      pageBuilder: (context, _, _) => builder(context),
      transitionsBuilder: (context, animation, _, child) {
        final progress = animation.drive(
          CurveTween(curve: Curves.easeOutCubic),
        );
        return FadeTransition(
          opacity: progress,
          child: SlideTransition(
            position: progress.drive(
              Tween(begin: const Offset(0, 0.035), end: Offset.zero),
            ),
            child: child,
          ),
        );
      },
    );
