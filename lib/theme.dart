import 'package:material_ui/material_ui.dart';

abstract final class FieldColors {
  static const background = Color(0xff141415);
  static const text = Color(0xfff3f1eb);
  static const muted = Color(0xffc1bfba);
  static const button = Color(0xffebe9e3);
  static const accent = Color(0xffff7064);
  static const line = Color(0xff454546);
}

final fieldTheme = ThemeData(
  brightness: Brightness.dark,
  scaffoldBackgroundColor: FieldColors.background,
  colorScheme: const ColorScheme.dark(
    surface: FieldColors.background,
    onSurface: FieldColors.text,
    primary: FieldColors.button,
    onPrimary: FieldColors.background,
  ),
);
