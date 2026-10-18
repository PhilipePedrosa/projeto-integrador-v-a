import 'package:conecta/core/presentation/theme/brand_colors.dart';
import 'package:flutter/cupertino.dart';

abstract final class ConectaTheme {
  static const inactiveTabColor = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF6C6C70),
    darkColor: Color(0xFF8E8E93),
  );

  static CupertinoThemeData light() {
    return const CupertinoThemeData(
      brightness: Brightness.light,
      primaryColor: BrandColors.green,
      scaffoldBackgroundColor: CupertinoColors.white,
    );
  }

  static CupertinoThemeData dark() {
    return const CupertinoThemeData(
      brightness: Brightness.dark,
      primaryColor: BrandColors.darkAccentGreen,
      scaffoldBackgroundColor: CupertinoColors.black,
    );
  }

  static CupertinoThemeData forBrightness(Brightness brightness) {
    return brightness == Brightness.dark ? dark() : light();
  }
}
