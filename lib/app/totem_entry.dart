import 'package:conecta/app/app_dependencies.dart';
import 'package:conecta/features/catalog/domain/get_fuels.dart';
import 'package:conecta/features/catalog/presentation/totem_cubit.dart';
import 'package:conecta/features/catalog/presentation/totem_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class TotemEntry extends StatelessWidget {
  const TotemEntry({super.key});

  @override
  Widget build(BuildContext context) {
    final dependencies = context.read<AppDependencies>();

    return BlocProvider(
      create: (_) =>
          TotemCubit(getFuels: GetFuels(dependencies.catalogRepository))
            ..load(),
      child: const TotemPage(),
    );
  }
}
