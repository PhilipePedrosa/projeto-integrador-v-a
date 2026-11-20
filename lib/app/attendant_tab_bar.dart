import 'package:conecta/app/operator_redemption.dart';
import 'package:conecta/app/operator_settings_entry.dart';
import 'package:conecta/app/totem_entry.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/redemption/presentation/attendant_home_page.dart';
import 'package:flutter/cupertino.dart';

class AttendantTabBar extends StatelessWidget {
  const AttendantTabBar({super.key});

  @override
  Widget build(BuildContext context) {
    return CupertinoTabScaffold(
      tabBar: CupertinoTabBar(
        inactiveColor: ConectaTheme.inactiveTabColor,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(CupertinoIcons.house),
            label: 'Início',
          ),
          BottomNavigationBarItem(
            icon: Icon(CupertinoIcons.gauge),
            label: 'Totem',
          ),
          BottomNavigationBarItem(
            icon: Icon(CupertinoIcons.gear),
            label: 'Ajustes',
          ),
        ],
      ),
      tabBuilder: (context, index) => switch (index) {
        1 => const TotemEntry(),
        2 => const OperatorSettingsEntry(),
        _ => AttendantHomePage(onRedeem: () => openOperatorRedemption(context)),
      },
    );
  }
}
