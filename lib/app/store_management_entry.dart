import 'package:conecta/app/app_dependencies.dart';
import 'package:conecta/core/domain/discount_type.dart';
import 'package:conecta/core/domain/product.dart';
import 'package:conecta/features/catalog/domain/get_discount_types.dart';
import 'package:conecta/features/catalog/domain/get_fuels.dart';
import 'package:conecta/features/catalog/domain/get_products.dart';
import 'package:conecta/features/catalog/domain/manage_catalog.dart';
import 'package:conecta/features/catalog/presentation/discount_form_cubit.dart';
import 'package:conecta/features/catalog/presentation/discount_form_page.dart';
import 'package:conecta/features/catalog/presentation/discount_types_cubit.dart';
import 'package:conecta/features/catalog/presentation/product_form_cubit.dart';
import 'package:conecta/features/catalog/presentation/product_form_page.dart';
import 'package:conecta/features/catalog/presentation/products_cubit.dart';
import 'package:conecta/features/catalog/presentation/store_management_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class StoreManagementEntry extends StatelessWidget {
  const StoreManagementEntry({super.key});

  @override
  Widget build(BuildContext context) {
    final dependencies = context.read<AppDependencies>();

    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => ProductsCubit(
            getProducts: GetProducts(dependencies.catalogRepository),
          )..load(),
        ),
        BlocProvider(
          create: (_) => DiscountTypesCubit(
            getDiscountTypes: GetDiscountTypes(dependencies.catalogRepository),
          )..load(),
        ),
      ],
      child: StoreManagementPage(
        onOpenProduct: (product) =>
            _openProduct(context, dependencies, product),
        onOpenDiscountType: (type) =>
            _openDiscountType(context, dependencies, type),
      ),
    );
  }

  static void _openProduct(
    BuildContext context,
    AppDependencies dependencies,
    Product? product,
  ) {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (formContext) => BlocProvider(
          create: (_) => ProductFormCubit(
            manageCatalog: ManageCatalog(dependencies.catalogRepository),
            imagePicker: dependencies.productImagePicker,
            product: product,
          ),
          child: ProductFormPage(onDone: () => Navigator.of(formContext).pop()),
        ),
      ),
    );
  }

  static void _openDiscountType(
    BuildContext context,
    AppDependencies dependencies,
    DiscountType? type,
  ) {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (formContext) => BlocProvider(
          create: (_) => DiscountFormCubit(
            manageCatalog: ManageCatalog(dependencies.catalogRepository),
            getFuels: GetFuels(dependencies.catalogRepository),
            discountType: type,
          )..load(),
          child: DiscountFormPage(
            onDone: () => Navigator.of(formContext).pop(),
          ),
        ),
      ),
    );
  }
}
