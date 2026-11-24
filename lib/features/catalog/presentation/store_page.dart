import 'package:conecta/core/domain/discount.dart';
import 'package:conecta/core/domain/product.dart';
import 'package:conecta/core/presentation/components/product_image.dart';
import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/core/presentation/theme/brand_colors.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/catalog/presentation/product_page.dart';
import 'package:conecta/features/catalog/presentation/store_cubit.dart';
import 'package:conecta/features/catalog/presentation/store_state.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class StorePage extends StatelessWidget {
  const StorePage({required this.onRedeem, super.key});

  final VoidCallback onRedeem;

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground,
      child: BlocBuilder<StoreCubit, StoreState>(
        builder: (context, state) => CustomScrollView(
          slivers: [
            const CupertinoSliverNavigationBar(
              largeTitle: Text('Loja de pontos'),
            ),
            if (state.points case final points?)
              SliverToBoxAdapter(
                child: _Points('${formatDecimal(points)} pontos'),
              ),
            if (state.availableDiscounts.isNotEmpty ||
                state.progress.isNotEmpty)
              SliverToBoxAdapter(child: _DiscountsSection(state)),
            ..._products(context, state),
          ],
        ),
      ),
    );
  }

  List<Widget> _products(BuildContext context, StoreState state) {
    return switch (state.products) {
      null => const [
        SliverToBoxAdapter(child: Center(child: CupertinoActivityIndicator())),
      ],
      [] => const [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: Text('Nenhum produto na loja.')),
          ),
        ),
      ],
      final products => [
        const SliverToBoxAdapter(child: _Header('Produtos')),
        SliverToBoxAdapter(
          child: GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            crossAxisCount: 2,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: 0.75,
            children: [
              for (final product in products)
                GestureDetector(
                  onTap: () => _open(context, product, state),
                  child: _ProductCard(product),
                ),
            ],
          ),
        ),
      ],
    };
  }

  void _open(BuildContext context, Product product, StoreState state) {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => ProductPage(
          product: product,
          points: state.points,
          onRedeem: onRedeem,
        ),
      ),
    );
  }
}

class _Points extends StatelessWidget {
  const _Points(this.text);

  static const _color = CupertinoDynamicColor.withBrightness(
    color: BrandColors.green,
    darkColor: BrandColors.darkAccentGreen,
  );

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Text(
        text,
        style: TextStyle(
          color: _color.resolveFrom(context),
          fontSize: 22,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 20, 32, 8),
      child: Text(
        text,
        style: TextStyle(
          color: ConectaTheme.secondaryTextColor.resolveFrom(context),
          fontSize: 15,
        ),
      ),
    );
  }
}

class _DiscountsSection extends StatelessWidget {
  const _DiscountsSection(this.state);

  final StoreState state;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Header('Descontos de abastecimento'),
        for (final discount in state.availableDiscounts)
          _AvailableDiscount(discount),
        if (state.progress.isNotEmpty)
          CupertinoListSection.insetGrouped(
            topMargin: 8,
            children: [
              for (final progress in state.progress) _ProgressRow(progress),
            ],
          ),
      ],
    );
  }
}

class _AvailableDiscount extends StatelessWidget {
  const _AvailableDiscount(this.discount);

  static const _text = TextStyle(color: CupertinoColors.black);

  final Discount discount;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: BrandColors.yellow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Desconto de ${formatMoney(discount.amount)}',
                  style: _text.copyWith(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${discount.type.fuel.name}, válido até '
                  '${formatDate(discount.validUntil.toLocal())}',
                  style: _text,
                ),
              ],
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: CupertinoColors.white,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Text('Disponível', style: _text),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressRow extends StatelessWidget {
  const _ProgressRow(this.progress);

  final DiscountProgress progress;

  @override
  Widget build(BuildContext context) {
    final secondary = TextStyle(
      color: ConectaTheme.secondaryTextColor.resolveFrom(context),
      fontSize: 15,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Desconto de ${formatMoney(progress.type.amount)}'),
              ),
              Text(
                'Faltam ${formatDecimal(progress.litersToNext)} L',
                style: secondary,
              ),
            ],
          ),
          Text(progress.type.fuel.name, style: secondary),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: SizedBox(
              height: 6,
              child: Stack(
                children: [
                  Container(
                    color: CupertinoColors.systemGrey5.resolveFrom(context),
                  ),
                  FractionallySizedBox(
                    widthFactor: progress.fraction,
                    child: Container(
                      color: CupertinoTheme.of(context).primaryColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard(this.product);

  final Product product;

  @override
  Widget build(BuildContext context) {
    final textTheme = CupertinoTheme.of(context).textTheme;

    return LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProductImage(product.imageUrl, size: constraints.maxWidth),
          const SizedBox(height: 8),
          Text(product.name, style: textTheme.textStyle),
          Text(
            '${formatDecimal(product.pointsCost)} pontos',
            style: textTheme.tabLabelTextStyle.copyWith(
              fontSize: 15,
              color: ConectaTheme.secondaryTextColor.resolveFrom(context),
            ),
          ),
        ],
      ),
    );
  }
}
