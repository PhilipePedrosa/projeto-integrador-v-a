import 'package:conecta/app/app_dependencies.dart';
import 'package:conecta/core/domain/fuel.dart';
import 'package:conecta/features/catalog/domain/get_fuels.dart';
import 'package:conecta/features/catalog/domain/manage_catalog.dart';
import 'package:conecta/features/catalog/presentation/fuel_form_cubit.dart';
import 'package:conecta/features/catalog/presentation/fuel_form_page.dart';
import 'package:conecta/features/catalog/presentation/fuel_management_page.dart';
import 'package:conecta/features/catalog/presentation/totem_cubit.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class FuelManagementEntry extends StatelessWidget {
  const FuelManagementEntry({super.key});

  @override
  Widget build(BuildContext context) {
    final dependencies = context.read<AppDependencies>();

    return BlocProvider(
      create: (_) =>
          TotemCubit(getFuels: GetFuels(dependencies.catalogRepository))
            ..load(),
      child: FuelManagementPage(
        onOpen: (fuel) => _openForm(context, dependencies, fuel),
      ),
    );
  }

  static void _openForm(
    BuildContext context,
    AppDependencies dependencies,
    Fuel? fuel,
  ) {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (formContext) => BlocProvider(
          create: (_) => FuelFormCubit(
            manageCatalog: ManageCatalog(dependencies.catalogRepository),
            fuel: fuel,
          ),
          child: FuelFormPage(onDone: () => Navigator.of(formContext).pop()),
        ),
      ),
    );
  }
}
