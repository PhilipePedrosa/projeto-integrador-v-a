import 'package:conecta/core/domain/product.dart';
import 'package:conecta/core/presentation/components/product_image.dart';
import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/core/presentation/theme/brand_colors.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/cupertino.dart';

class ProductPage extends StatelessWidget {
  const ProductPage({required this.product, required this.points, super.key});

  static const _costColor = CupertinoDynamicColor.withBrightness(
    color: BrandColors.green,
    darkColor: BrandColors.darkAccentGreen,
  );

  static const _imageSize = 240.0;

  final Product product;
  final Decimal? points;

  @override
  Widget build(BuildContext context) {
    final secondary = TextStyle(
      color: ConectaTheme.secondaryTextColor.resolveFrom(context),
      fontSize: 15,
    );

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(middle: Text(product.name)),
      child: SafeArea(
        child: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Center(
                child: ProductImage(product.imageUrl, size: _imageSize),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Valor de referência: ${formatMoney(product.price)}',
                    style: secondary,
                  ),
                ],
              ),
            ),
            CupertinoListSection.insetGrouped(
              header: const Text('Resgate'),
              children: [
                CupertinoListTile(
                  title: const Text('Custo'),
                  trailing: Text(
                    _points(product.pointsCost),
                    style: TextStyle(
                      color: _costColor.resolveFrom(context),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (points case final balance?) ..._balance(balance, secondary),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 36),
              child: Text('O resgate é feito no posto.', style: secondary),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _balance(Decimal balance, TextStyle secondary) {
    final after = balance - product.pointsCost;

    return [
      CupertinoListTile(
        title: const Text('Seu saldo'),
        trailing: Text(_points(balance), style: secondary),
      ),
      if (after >= Decimal.zero)
        CupertinoListTile(
          title: const Text('Saldo após o resgate'),
          trailing: Text(_points(after), style: secondary),
        )
      else
        CupertinoListTile(
          title: const Text('Pontos que faltam'),
          trailing: Text(_points(-after), style: secondary),
        ),
    ];
  }

  static String _points(Decimal value) => '${formatDecimal(value)} pts';
}
