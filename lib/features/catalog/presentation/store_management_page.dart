import 'package:conecta/core/domain/product.dart';
import 'package:conecta/core/presentation/components/product_image.dart';
import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/features/catalog/presentation/store_cubit.dart';
import 'package:conecta/features/catalog/presentation/store_state.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class StoreManagementPage extends StatelessWidget {
  const StoreManagementPage({required this.onOpenProduct, super.key});

  final ValueChanged<Product?> onOpenProduct;

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('Loja')),
      child: SafeArea(
        child: BlocBuilder<StoreCubit, StoreState>(
          builder: (context, state) => ListView(
            children: [
              CupertinoListSection.insetGrouped(
                header: const Text('Produtos'),
                children: [
                  for (final product in state.products ?? const <Product>[])
                    CupertinoListTile(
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
                  SizedBox(
                    height: 48,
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
