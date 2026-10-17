import 'package:flutter/material.dart';

abstract final class ClubColors {
  static const ink = Color(0xFF101B2A);
  static const inkSoft = Color(0xFF1A2A3E);
  static const gold = Color(0xFFE8B95B);
  static const goldDark = Color(0xFFB88527);
  static const paper = Color(0xFFF5F4F0);
  static const surface = Color(0xFFFFFFFF);
  static const muted = Color(0xFF7F8995);
  static const line = Color(0xFFE9E8E3);
  static const green = Color(0xFF2F785C);
  static const red = Color(0xFFB9544B);
}

ThemeData buildClubTheme() {
  final colorScheme = ColorScheme.fromSeed(
    seedColor: ClubColors.ink,
    brightness: Brightness.light,
    primary: ClubColors.ink,
    secondary: ClubColors.gold,
    surface: ClubColors.surface,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    iconTheme: const IconThemeData(color: ClubColors.ink),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStatePropertyAll(ClubColors.ink),
      ),
    ),
    scaffoldBackgroundColor: ClubColors.paper,
    appBarTheme: const AppBarTheme(
      backgroundColor: ClubColors.paper,
      foregroundColor: ClubColors.ink,
      elevation: 0,
      centerTitle: false,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: ClubColors.surface,
      indicatorColor: ClubColors.gold.withValues(alpha: 0.2),
      iconTheme: const WidgetStatePropertyAll(
        IconThemeData(color: ClubColors.ink),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 11,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? ClubColors.ink : ClubColors.muted,
        );
      }),
    ),
  );
}
