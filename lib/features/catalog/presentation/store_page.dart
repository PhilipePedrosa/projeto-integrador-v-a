import 'package:conecta/core/domain/product.dart';
import 'package:conecta/core/presentation/components/product_image.dart';
import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/features/catalog/presentation/store_cubit.dart';
import 'package:conecta/features/catalog/presentation/store_state.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class StorePage extends StatelessWidget {
  const StorePage({super.key});

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Loja de pontos'),
      ),
      child: SafeArea(
        child: BlocBuilder<StoreCubit, StoreState>(
          builder: (context, state) => switch (state.products) {
            null => const Center(child: CupertinoActivityIndicator()),
            [] => const Center(child: Text('Nenhum produto na loja.')),
            final products => GridView.count(
              crossAxisCount: 2,
              padding: const EdgeInsets.all(16),
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 0.75,
              children: [for (final product in products) _ProductCard(product)],
            ),
          },
        ),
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
              color: CupertinoColors.secondaryLabel.resolveFrom(context),
            ),
          ),
        ],
      ),
    );
  }
}
