import 'package:conecta/app/app_dependencies.dart';
import 'package:conecta/app/customer_redemption.dart';
import 'package:conecta/features/catalog/domain/get_discount_types.dart';
import 'package:conecta/features/catalog/domain/get_products.dart';
import 'package:conecta/features/catalog/presentation/store_cubit.dart';
import 'package:conecta/features/catalog/presentation/store_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class StoreEntry extends StatelessWidget {
  const StoreEntry({super.key});

  @override
  Widget build(BuildContext context) {
    final dependencies = context.read<AppDependencies>();

    return BlocProvider(
      create: (_) => StoreCubit(
        getProducts: GetProducts(dependencies.catalogRepository),
        getDiscountTypes: GetDiscountTypes(dependencies.catalogRepository),
        walletRepository: dependencies.walletRepository,
      )..load(),
      child: Builder(
        builder: (context) => StorePage(
          onRedeem: (order) => openCustomerRedemption(
            context,
            order,
            onCompleted: context.read<StoreCubit>().clearOrder,
          ),
        ),
      ),
    );
  }
}
