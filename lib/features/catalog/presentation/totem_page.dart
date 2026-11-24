import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/features/catalog/presentation/totem_cubit.dart';
import 'package:conecta/features/catalog/presentation/totem_state.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class TotemPage extends StatelessWidget {
  const TotemPage({super.key});

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground,
      navigationBar: const ConectaNavigationBar(title: 'Totem de preços'),
      child: SafeArea(
        child: BlocBuilder<TotemCubit, TotemState>(
          builder: (context, state) => switch (state.fuels) {
            null => const Center(child: CupertinoActivityIndicator()),
            [] => const Center(child: Text('Nenhum combustível cadastrado.')),
            final fuels => ListView(
              children: [
                CupertinoListSection.insetGrouped(
                  header: const Text('Preço por litro'),
                  footer: Text(
                    'Atualizado em ${formatDateTime(state.lastUpdate!)}',
                  ),
                  children: [
                    for (final fuel in fuels)
                      CupertinoListTile(
                        title: Text(fuel.name),
                        trailing: Text(formatMoney(fuel.pricePerLiter)),
                      ),
                  ],
                ),
              ],
            ),
          },
        ),
      ),
    );
  }
}
