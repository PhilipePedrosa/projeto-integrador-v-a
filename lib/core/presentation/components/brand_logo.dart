import 'package:flutter/cupertino.dart';

class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, required this.width});

  static const plateKey = Key('brandLogoPlate');
  static const _assetName = 'assets/images/logo_hot_petro.png';
  static const _semanticLabel = 'Hot Petro Auto Posto';
  static const _platePadding = 12.0;
  static const _plateRadius = Radius.circular(12);

  final double width;

  @override
  Widget build(BuildContext context) {
    final logo = Image.asset(
      _assetName,
      width: width,
      semanticLabel: _semanticLabel,
    );
    if (CupertinoTheme.brightnessOf(context) == Brightness.light) {
      return logo;
    }

    return DecoratedBox(
      key: plateKey,
      decoration: const BoxDecoration(
        color: CupertinoColors.white,
        borderRadius: BorderRadius.all(_plateRadius),
      ),
      child: Padding(padding: const EdgeInsets.all(_platePadding), child: logo),
    );
  }
}
