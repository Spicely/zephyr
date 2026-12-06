part of 'app_theme.dart';

class ThemeTokens extends ThemeExtension<ThemeTokens> {
  final Color themeColor, gray, subColor, unSelectedColor, selectedColor, unlockColor, scaffoldBackgroundColor;
  final List<Color> gradientColors, tagGradientColors, colors;

  const ThemeTokens({
    required this.themeColor,
    required this.gray,
    required this.subColor,
    required this.gradientColors,
    required this.unSelectedColor,
    required this.selectedColor,
    this.unlockColor = const Color.fromRGBO(27, 38, 31, 1),
    this.scaffoldBackgroundColor = const Color.fromRGBO(247, 247, 247, 1),
    this.tagGradientColors = const [Color.fromRGBO(255, 109, 63, 1), Color.fromRGBO(255, 97, 75, 1)],
    this.colors = const [Color.fromRGBO(224, 46, 34, 1), Color.fromRGBO(255, 82, 27, 1), Color.fromRGBO(252, 195, 44, 1)],
  });

  BorderRadius get borderRadius => BorderRadius.circular(8.r);

  @override
  ThemeTokens copyWith({
    Color? themeColor, Color? gray, Color? subColor,
    Color? unSelectedColor, Color? selectedColor, Color? unlockColor, Color? scaffoldBackgroundColor,
    List<Color>? gradientColors, List<Color>? tagGradientColors, List<Color>? colors,
  }) => ThemeTokens(
    themeColor: themeColor ?? this.themeColor,
    gray: gray ?? this.gray,
    subColor: subColor ?? this.subColor,
    gradientColors: gradientColors ?? this.gradientColors,
    unSelectedColor: unSelectedColor ?? this.unSelectedColor,
    selectedColor: selectedColor ?? this.selectedColor,
    unlockColor: unlockColor ?? this.unlockColor,
    scaffoldBackgroundColor: scaffoldBackgroundColor ?? this.scaffoldBackgroundColor,
    tagGradientColors: tagGradientColors ?? this.tagGradientColors,
    colors: colors ?? this.colors,
  );

  @override
  ThemeTokens lerp(ThemeExtension<ThemeTokens>? other, double t) {
    if (other is! ThemeTokens) return this;
    List<Color> lerpList(List<Color> a, List<Color> b) =>
        a.length != b.length ? (t < 0.5 ? a : b) : [for (var i = 0; i < a.length; i++) Color.lerp(a[i], b[i], t)!];
    return ThemeTokens(
      themeColor: Color.lerp(themeColor, other.themeColor, t)!,
      gray: Color.lerp(gray, other.gray, t)!,
      subColor: Color.lerp(subColor, other.subColor, t)!,
      gradientColors: lerpList(gradientColors, other.gradientColors),
      unSelectedColor: Color.lerp(unSelectedColor, other.unSelectedColor, t)!,
      selectedColor: Color.lerp(selectedColor, other.selectedColor, t)!,
      unlockColor: Color.lerp(unlockColor, other.unlockColor, t)!,
      scaffoldBackgroundColor: Color.lerp(scaffoldBackgroundColor, other.scaffoldBackgroundColor, t)!,
      tagGradientColors: lerpList(tagGradientColors, other.tagGradientColors),
      colors: lerpList(colors, other.colors),
    );
  }

  static const light = ThemeTokens(
    themeColor: Colors.white,
    gray: Color.fromRGBO(179, 179, 179, 1),
    subColor: Color.fromRGBO(127, 127, 127, 1),
    gradientColors: [Color.fromRGBO(37, 234, 231, 1), Color.fromRGBO(136, 249, 146, 1)],
    unSelectedColor: Color.fromRGBO(246, 246, 246, 1),
    selectedColor: Color.fromRGBO(229, 250, 240, 1),
  );

  static const dark = ThemeTokens(
    themeColor: Color.fromRGBO(32, 31, 41, 1),
    gray: Color.fromRGBO(179, 179, 179, 1),
    subColor: Color.fromRGBO(127, 127, 127, 1),
    gradientColors: [Color.fromRGBO(37, 234, 231, 1), Color.fromRGBO(136, 249, 146, 1)],
    unSelectedColor: Color.fromRGBO(246, 246, 246, 1),
    selectedColor: Color.fromRGBO(229, 250, 240, 1),
  );
}

extension ThemeTokensX on BuildContext {
  ThemeTokens get tokens => Theme.of(this).extension<ThemeTokens>() ?? ThemeTokens.light;
  ThemeTokens get eTheme => tokens;
}
