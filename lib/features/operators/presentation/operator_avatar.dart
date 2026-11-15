import 'package:conecta/core/presentation/theme/brand_colors.dart';
import 'package:flutter/cupertino.dart';

class OperatorAvatar extends StatelessWidget {
  const OperatorAvatar(this.name, {this.size = 40, super.key});

  final String name;
  final double size;

  static const _background = CupertinoDynamicColor.withBrightness(
    color: BrandColors.deepGreen,
    darkColor: BrandColors.darkAccentGreen,
  );
  static const _foreground = CupertinoDynamicColor.withBrightness(
    color: CupertinoColors.white,
    darkColor: CupertinoColors.black,
  );

  String get _initials {
    final words = name.trim().split(RegExp(r'\s+'));
    final letters = words.length == 1
        ? words.first.substring(0, 1)
        : '${words.first[0]}${words.last[0]}';

    return letters.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _background.resolveFrom(context),
          shape: BoxShape.circle,
        ),
        child: Text(
          _initials,
          style: TextStyle(
            color: _foreground.resolveFrom(context),
            fontSize: size * 0.4,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
