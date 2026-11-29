import 'package:conecta/core/domain/product.dart';
import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/core/presentation/components/product_image.dart';
import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/core/presentation/theme/brand_colors.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/cupertino.dart';

class ProductPage extends StatefulWidget {
  const ProductPage({
    required this.product,
    required this.points,
    required this.quantity,
    required this.onAdd,
    required this.otherItems,
    super.key,
  });

  final Product product;
  final Decimal? points;
  final int quantity;
  final ValueChanged<int> onAdd;
  final Decimal otherItems;

  @override
  State<ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends State<ProductPage> {
  static const _costColor = CupertinoDynamicColor.withBrightness(
    color: BrandColors.green,
    darkColor: BrandColors.darkAccentGreen,
  );

  static const _imageSize = 240.0;

  late var _quantity = _inOrder ? widget.quantity : 1;

  Product get product => widget.product;

  bool get _inOrder => widget.quantity > 0;

  bool get _removes => _quantity == 0;

  @override
  Widget build(BuildContext context) {
    final secondary = TextStyle(
      color: ConectaTheme.secondaryTextColor.resolveFrom(context),
      fontSize: 15,
    );

    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground,
      navigationBar: ConectaNavigationBar(title: product.name),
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
                if (widget.points case final balance?)
                  ..._balance(balance, secondary),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 36),
              child: Text(
                'O resgate é feito no posto. Adicione o item ao pedido e toque '
                'em Resgatar pontos, na loja, perto do frentista.',
                style: secondary,
              ),
            ),
            _QuantityControl(
              quantity: _quantity,
              minimum: _inOrder ? 0 : 1,
              onChanged: (quantity) => setState(() => _quantity = quantity),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: CupertinoButton.filled(
                color: _removes ? CupertinoColors.destructiveRed : null,
                onPressed: () {
                  widget.onAdd(_quantity);
                  Navigator.of(context).pop();
                },
                child: Text(
                  _removes ? 'Remover do pedido' : 'Adicionar ao pedido',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _balance(Decimal balance, TextStyle secondary) {
    final after =
        balance -
        widget.otherItems -
        product.pointsCost * Decimal.fromInt(_quantity);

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

class _QuantityControl extends StatelessWidget {
  const _QuantityControl({
    required this.quantity,
    required this.minimum,
    required this.onChanged,
  });

  final int quantity;
  final int minimum;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Semantics(
            label: 'Diminuir a quantidade',
            button: true,
            excludeSemantics: true,
            child: CupertinoButton(
              minimumSize: const Size.square(48),
              onPressed: quantity > minimum
                  ? () => onChanged(quantity - 1)
                  : null,
              child: const Icon(CupertinoIcons.minus_circle),
            ),
          ),
          SizedBox(
            width: 48,
            child: Text(
              '$quantity',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
            ),
          ),
          Semantics(
            label: 'Aumentar a quantidade',
            button: true,
            excludeSemantics: true,
            child: CupertinoButton(
              minimumSize: const Size.square(48),
              onPressed: () => onChanged(quantity + 1),
              child: const Icon(CupertinoIcons.plus_circle),
            ),
          ),
        ],
      ),
    );
  }
}
