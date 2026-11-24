import 'package:conecta/app/app_dependencies.dart';
import 'package:conecta/app/operator_redemption.dart';
import 'package:conecta/app/operator_settings_entry.dart';
import 'package:conecta/app/totem_entry.dart';
import 'package:conecta/core/presentation/components/glass_tab_scaffold.dart';
import 'package:conecta/features/redemption/domain/list_my_redemptions.dart';
import 'package:conecta/features/redemption/presentation/attendant_home_cubit.dart';
import 'package:conecta/features/redemption/presentation/attendant_home_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AttendantTabBar extends StatelessWidget {
  const AttendantTabBar({super.key});

  @override
  Widget build(BuildContext context) {
    return GlassTabScaffold(
      items: const [
        GlassTabItem(icon: CupertinoIcons.house, label: 'Início'),
        GlassTabItem(icon: CupertinoIcons.gauge, label: 'Totem'),
        GlassTabItem(icon: CupertinoIcons.gear, label: 'Ajustes'),
      ],
      tabBuilder: (context, index) => switch (index) {
        1 => const TotemEntry(),
        2 => const OperatorSettingsEntry(),
        _ => BlocProvider(
          create: (_) => AttendantHomeCubit(
            listMyRedemptions: ListMyRedemptions(
              context.read<AppDependencies>().redemptionRepository,
            ),
          )..load(),
          child: Builder(
            builder: (context) => AttendantHomePage(
              onRedeem: () async {
                await openOperatorRedemption(context);

                if (context.mounted) {
                  await context.read<AttendantHomeCubit>().load();
                }
              },
            ),
          ),
        ),
      },
    );
  }
}
