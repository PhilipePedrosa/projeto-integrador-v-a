import 'package:conecta/app/admin_home_entry.dart';
import 'package:conecta/app/fuel_management_entry.dart';
import 'package:conecta/app/operator_settings_entry.dart';
import 'package:conecta/app/store_management_entry.dart';
import 'package:conecta/app/users_entry.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:flutter/cupertino.dart';

class AdminTabBar extends StatelessWidget {
  const AdminTabBar({super.key});

  @override
  Widget build(BuildContext context) {
    return CupertinoTabScaffold(
      tabBar: CupertinoTabBar(
        iconSize: ConectaTheme.tabIconSize,
        inactiveColor: ConectaTheme.inactiveTabColor,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(CupertinoIcons.house),
            label: 'Início',
          ),
          BottomNavigationBarItem(
            icon: Icon(CupertinoIcons.person_2),
            label: 'Usuários',
          ),
          BottomNavigationBarItem(
            icon: Icon(CupertinoIcons.bag),
            label: 'Loja',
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
        1 => const UsersEntry(),
        2 => const StoreManagementEntry(),
        3 => const FuelManagementEntry(),
        4 => const OperatorSettingsEntry(),
        _ => const AdminHomeEntry(),
      },
    );
  }
}
