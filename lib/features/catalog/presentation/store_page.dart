import 'package:conecta/core/domain/discount.dart';
import 'package:conecta/core/domain/product.dart';
import 'package:conecta/core/presentation/components/error_message.dart';
import 'package:conecta/core/presentation/components/large_title_scaffold.dart';
import 'package:conecta/core/presentation/components/product_image.dart';
import 'package:conecta/core/presentation/components/redeem_button.dart';
import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/core/presentation/theme/brand_colors.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/catalog/presentation/product_page.dart';
import 'package:conecta/features/catalog/presentation/store_cubit.dart';
import 'package:conecta/features/catalog/presentation/store_state.dart';
import 'package:conecta/features/redemption/domain/redemption_cart.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class StorePage extends StatelessWidget {
  const StorePage({required this.onRedeem, super.key});

  final ValueChanged<RedemptionCart> onRedeem;

  @override
  Widget build(BuildContext context) {
    return LargeTitleScaffold(
      title: 'Loja de pontos',
      backgroundColor: CupertinoColors.systemGroupedBackground,
      builder: (context, scrollController, largeTitle) =>
          BlocBuilder<StoreCubit, StoreState>(
            builder: (context, state) => Column(
              children: [
                Expanded(
                  child: CustomScrollView(
                    controller: scrollController,
                    slivers: [
                      largeTitle,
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
                if (!state.order.isEmpty)
                  _OrderBar(
                    state,
                    onRedeem: onRedeem,
                    onClear: context.read<StoreCubit>().clearOrder,
                  ),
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
                  child: _ProductCard(
                    product,
                    quantity: state.order.quantityOf(product),
                  ),
                ),
            ],
          ),
        ),
      ],
    };
  }

  void _open(BuildContext context, Product product, StoreState state) {
    final cubit = context.read<StoreCubit>();

    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => ProductPage(
          product: product,
          points: state.points,
          quantity: state.order.quantityOf(product),
          otherItems: state.order.withQuantity(product, 0).total,
          onAdd: (quantity) => cubit.changeQuantity(
            product,
            quantity - cubit.state.order.quantityOf(product),
          ),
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
          GestureDetector(
            onTap: () => context.read<StoreCubit>().toggle(discount),
            child: _AvailableDiscount(
              discount,
              chosen: state.isInOrder(discount),
            ),
          ),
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
  const _AvailableDiscount(this.discount, {required this.chosen});

  static const _text = TextStyle(color: CupertinoColors.black);

  final Discount discount;
  final bool chosen;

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
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Text(chosen ? 'No pedido' : 'Disponível', style: _text),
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
  const _ProductCard(this.product, {required this.quantity});

  final Product product;
  final int quantity;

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
          if (quantity > 0)
            Text(
              '$quantity× no pedido',
              style: TextStyle(
                color: CupertinoTheme.of(context).primaryColor,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }
}

class _OrderBar extends StatelessWidget {
  static const _clearWidth = 64.0;

  const _OrderBar(this.state, {required this.onRedeem, required this.onClear});

  final StoreState state;
  final ValueChanged<RedemptionCart> onRedeem;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final order = state.order;
    final count =
        order.products.fold(0, (sum, item) => sum + item.$2) +
        order.discounts.length;

    return Container(
      color: CupertinoColors.secondarySystemGroupedBackground.resolveFrom(
        context,
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const SizedBox(width: _clearWidth),
                Expanded(
                  child: Text(
                    '$count ${count == 1 ? 'item' : 'itens'} · '
                    '${formatDecimal(order.total)} pontos',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                SizedBox(
                  width: _clearWidth,
                  child: CupertinoButton(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(_clearWidth, 44),
                    onPressed: onClear,
                    child: const Text(
                      'Limpar',
                      style: TextStyle(color: CupertinoColors.destructiveRed),
                    ),
                  ),
                ),
              ],
            ),
            if (state.exceedsBalance)
              const ErrorMessage('Os seus pontos não bastam para este pedido.'),
            const SizedBox(height: 8),
            RedeemButton(
              onPressed: state.exceedsBalance ? null : () => onRedeem(order),
            ),
          ],
        ),
      ),
    );
  }
}
