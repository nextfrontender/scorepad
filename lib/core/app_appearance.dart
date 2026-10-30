import 'package:flutter/material.dart';

enum ClubThemeVariant { classic, forest, ocean }

enum ClubFont { system, serif, monospace }

class AppAppearance {
  const AppAppearance({
    this.themeVariant = ClubThemeVariant.classic,
    this.themeMode = ThemeMode.system,
    this.font = ClubFont.system,
    this.textScale = 1,
  });

  final ClubThemeVariant themeVariant;
  final ThemeMode themeMode;
  final ClubFont font;
  final double textScale;

  AppAppearance copyWith({
    ClubThemeVariant? themeVariant,
    ThemeMode? themeMode,
    ClubFont? font,
    double? textScale,
  }) {
    return AppAppearance(
      themeVariant: themeVariant ?? this.themeVariant,
      themeMode: themeMode ?? this.themeMode,
      font: font ?? this.font,
      textScale: textScale ?? this.textScale,
    );
  }

  Map<String, Object> toJson() => {
        'themeVariant': themeVariant.name,
        'themeMode': themeMode.name,
        'font': font.name,
        'textScale': textScale,
      };

  factory AppAppearance.fromJson(Map<String, dynamic> json) {
    return AppAppearance(
      themeVariant: ClubThemeVariant.values.firstWhere(
        (value) => value.name == json['themeVariant'],
        orElse: () => ClubThemeVariant.classic,
      ),
      themeMode: ThemeMode.values.firstWhere(
        (value) => value.name == json['themeMode'],
        orElse: () => ThemeMode.system,
      ),
      font: ClubFont.values.firstWhere(
        (value) => value.name == json['font'],
        orElse: () => ClubFont.system,
      ),
      textScale: switch (json['textScale']) {
        num value when value >= 0.85 && value <= 1.3 => value.toDouble(),
        _ => 1,
      },
    );
  }
}
