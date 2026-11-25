import 'package:conecta/core/domain/discount_type.dart';
import 'package:conecta/core/domain/product.dart';
import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/core/presentation/components/product_image.dart';
import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/features/catalog/presentation/discount_types_cubit.dart';
import 'package:conecta/features/catalog/presentation/products_cubit.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class StoreManagementPage extends StatelessWidget {
  const StoreManagementPage({
    required this.onOpenProduct,
    required this.onOpenDiscountType,
    super.key,
  });

  static const _productRowPadding = EdgeInsetsDirectional.fromSTEB(
    20,
    8,
    14,
    8,
  );

  final ValueChanged<Product?> onOpenProduct;
  final ValueChanged<DiscountType?> onOpenDiscountType;

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground,
      navigationBar: const ConectaNavigationBar(title: 'Loja'),
      child: SafeArea(
        child: BlocBuilder<ProductsCubit, List<Product>?>(
          builder: (context, products) => ListView(
            children: [
              _DiscountTypesSection(onOpen: onOpenDiscountType),
              CupertinoListSection.insetGrouped(
                header: const Text('Produtos'),
                children: [
                  for (final product in products ?? const <Product>[])
                    CupertinoListTile(
                      padding: _productRowPadding,
                      leadingSize: 48,
                      leading: ProductImage(product.imageUrl),
                      title: Text(product.name),
                      subtitle: Text(
                        '${formatDecimal(product.pointsCost)} pontos',
                      ),
                      additionalInfo: Text(formatMoney(product.price)),
                      trailing: const CupertinoListTileChevron(),
                      onTap: () => onOpenProduct(product),
                    ),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: CupertinoListTile(
                      leading: const Icon(CupertinoIcons.add_circled),
                      title: const Text('Adicionar produto'),
                      onTap: () => onOpenProduct(null),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DiscountTypesSection extends StatelessWidget {
  const _DiscountTypesSection({required this.onOpen});

  final ValueChanged<DiscountType?> onOpen;

  @override
  Widget build(BuildContext context) {
    final types =
        context.watch<DiscountTypesCubit>().state.discountTypes ??
        const <DiscountType>[];

    return CupertinoListSection.insetGrouped(
      header: const Text('Descontos de abastecimento'),
      children: [
        for (final type in types)
          CupertinoListTile(
            title: Text(
              '${formatMoney(type.amount)} a cada '
              '${formatDecimal(type.milestoneLiters)} L',
            ),
            subtitle: Text(_details(type)),
            trailing: const CupertinoListTileChevron(),
            onTap: () => onOpen(type),
          ),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: CupertinoListTile(
            leading: const Icon(CupertinoIcons.add_circled),
            title: const Text('Adicionar desconto'),
            onTap: () => onOpen(null),
          ),
        ),
      ],
    );
  }

  static String _details(DiscountType type) {
    final days = type.validityDays == 1 ? '1 dia' : '${type.validityDays} dias';
    final accumulation = type.nonCumulative ? 'não acumula' : 'acumula';

    return '${type.fuel.name}, validade de $days, $accumulation';
  }
}
