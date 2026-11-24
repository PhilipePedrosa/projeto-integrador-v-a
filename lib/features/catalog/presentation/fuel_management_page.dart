import 'package:conecta/core/domain/fuel.dart';
import 'package:conecta/core/presentation/components/bar_button.dart';
import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/features/catalog/presentation/totem_cubit.dart';
import 'package:conecta/features/catalog/presentation/totem_state.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class FuelManagementPage extends StatelessWidget {
  const FuelManagementPage({required this.onOpen, super.key});

  final ValueChanged<Fuel?> onOpen;

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground,
      navigationBar: ConectaNavigationBar(
        title: 'Totem',
        actions: [
          BarButton.icon(
            CupertinoIcons.add,
            label: 'Adicionar combustível',
            onPressed: () => onOpen(null),
          ),
        ],
      ),
      child: SafeArea(
        child: BlocBuilder<TotemCubit, TotemState>(
          builder: (context, state) => switch (state.fuels) {
            null => const Center(child: CupertinoActivityIndicator()),
            [] => const Center(child: Text('Nenhum combustível cadastrado.')),
            final fuels => ListView(
              children: [
                CupertinoListSection.insetGrouped(
                  footer: Text(
                    'Atualizado em ${formatDateTime(state.lastUpdate!)}',
                  ),
                  children: [
                    for (final fuel in fuels)
                      CupertinoListTile(
                        title: Text(fuel.name),
                        subtitle: Text(
                          '${formatDecimal(fuel.pointsPerLiter)} pontos por '
                          'litro',
                        ),
                        additionalInfo: Text(formatMoney(fuel.pricePerLiter)),
                        trailing: const CupertinoListTileChevron(),
                        onTap: () => onOpen(fuel),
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
