import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

part 'theme_tokens.dart';

abstract final class AppTheme {
  static final ThemeData light = ThemeData(
    extensions: const <ThemeExtension<ThemeTokens>>[ThemeTokens.light],
    brightness: Brightness.light,
    colorScheme: const ColorScheme.light(primary: Colors.green),
  );

  static final ThemeData dark = ThemeData(
    extensions: const <ThemeExtension<ThemeTokens>>[ThemeTokens.dark],
    brightness: Brightness.dark,
    colorScheme: const ColorScheme.dark(primary: Colors.green),
  );
}
