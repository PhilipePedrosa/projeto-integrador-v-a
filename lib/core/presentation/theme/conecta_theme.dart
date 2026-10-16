import 'package:conecta/core/presentation/theme/brand_colors.dart';
import 'package:flutter/cupertino.dart';

abstract final class ConectaTheme {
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
}
