import 'package:material_ui/material_ui.dart';

abstract final class FieldColors {
  static const background = Color(0xff141415);
  static const surface = Color(0xff1d1d1e);
  static const text = Color(0xfff3f1eb);
  static const muted = Color(0xffc1bfba);
  static const button = Color(0xffebe9e3);
  static const accent = Color(0xffff7064);
  static const accentSurface = Color(0xff2e2020);
  static const accentLine = Color(0xff74413e);
  static const line = Color(0xff454546);
}

abstract final class FieldType {
  static const heading = TextStyle(
    fontSize: 32,
    height: 1.1,
    letterSpacing: -.8,
    fontWeight: FontWeight.w500,
  );
}

const _buttonShape = StadiumBorder();
const _inputBorder = OutlineInputBorder(
  borderRadius: BorderRadius.all(Radius.circular(12)),
  borderSide: BorderSide(color: FieldColors.line),
);

final fieldTheme = ThemeData(
  brightness: Brightness.dark,
  scaffoldBackgroundColor: FieldColors.background,
  colorScheme: const ColorScheme.dark(
    surface: FieldColors.background,
    onSurface: FieldColors.text,
    primary: FieldColors.accent,
    primaryContainer: FieldColors.accentSurface,
    onPrimaryContainer: FieldColors.text,
    onPrimary: FieldColors.background,
    secondary: FieldColors.accent,
    onSecondary: FieldColors.background,
    secondaryContainer: FieldColors.accentSurface,
    onSecondaryContainer: FieldColors.text,
    surfaceContainerLow: FieldColors.surface,
    surfaceContainer: FieldColors.surface,
    surfaceContainerHigh: Color(0xff252527),
    surfaceContainerHighest: Color(0xff2e2e30),
    outlineVariant: FieldColors.line,
    onSurfaceVariant: FieldColors.muted,
    outline: FieldColors.line,
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(foregroundColor: FieldColors.button),
  ),
  textSelectionTheme: const TextSelectionThemeData(
    cursorColor: FieldColors.accent,
    selectionColor: FieldColors.accentLine,
    selectionHandleColor: FieldColors.accent,
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: FieldColors.background,
    foregroundColor: FieldColors.text,
    surfaceTintColor: Colors.transparent,
    centerTitle: false,
    titleSpacing: 4,
    titleTextStyle: TextStyle(
      color: FieldColors.muted,
      fontSize: 16,
      fontWeight: FontWeight.w500,
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: FieldColors.accent,
      foregroundColor: FieldColors.background,
      minimumSize: const Size(0, 52),
      shape: _buttonShape,
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(0, 48),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
    ),
  ),
  inputDecorationTheme: const InputDecorationTheme(
    filled: true,
    fillColor: FieldColors.surface,
    border: _inputBorder,
    enabledBorder: _inputBorder,
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide(color: FieldColors.muted),
    ),
    contentPadding: EdgeInsets.all(16),
  ),
);
