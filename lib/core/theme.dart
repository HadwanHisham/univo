import 'package:flutter/material.dart';

/// Univo brand colours: indigo to violet.
abstract final class Brand {
  static const indigo = Color(0xFF5B4FE9);
  static const violet = Color(0xFF9B5CF6);

  /// The heart of a liked post.
  static const like = Color(0xFFE8466A);
  static const gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [indigo, violet],
  );
}

ThemeData buildTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: Brand.indigo,
    brightness: brightness,
  ).copyWith(primary: isDark ? const Color(0xFFB3A8FF) : Brand.indigo);
  final background = isDark ? const Color(0xFF0F0F14) : Colors.white;
  final field = isDark ? const Color(0xFF1C1C24) : const Color(0xFFF3F2F8);

  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
  );

  return base.copyWith(
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: base.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant.withValues(alpha: isDark ? 0.35 : 0.6),
      thickness: 0.6,
      space: 0,
    ),
    // Screens fade and slide forward instead of the default zoom.
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
    }),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: background,
      surfaceTintColor: Colors.transparent,
      // Selected tabs show a filled icon, so no pill behind it.
      indicatorColor: Colors.transparent,
      iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? scheme.onSurface
                : scheme.onSurfaceVariant,
          )),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
      height: 64,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: field,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.primary, width: 1.4),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 50),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 50),
        shape: const StadiumBorder(),
        side: BorderSide(color: scheme.outlineVariant),
        foregroundColor: scheme.onSurface,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: const StadiumBorder(),
      side: BorderSide(color: scheme.outlineVariant),
      showCheckmark: false,
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: background,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
    ),
  );
}

/// Soft background colours for nickname avatars (index chosen from the nickname).
const _avatarHues = <double>[250, 275, 300, 330, 10, 35, 160, 190, 210, 125];

Color avatarColor(int index, Brightness brightness) {
  final hue = _avatarHues[index % _avatarHues.length];
  return brightness == Brightness.dark
      ? HSLColor.fromAHSL(1, hue, 0.35, 0.28).toColor()
      : HSLColor.fromAHSL(1, hue, 0.70, 0.90).toColor();
}

int get avatarColorCount => _avatarHues.length;
