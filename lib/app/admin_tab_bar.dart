import 'package:conecta/app/admin_home_entry.dart';
import 'package:conecta/app/fuel_management_entry.dart';
import 'package:conecta/app/operator_settings_entry.dart';
import 'package:conecta/app/store_management_entry.dart';
import 'package:conecta/app/users_entry.dart';
import 'package:conecta/core/presentation/components/glass_tab_scaffold.dart';
import 'package:flutter/cupertino.dart';

class AdminTabBar extends StatelessWidget {
  const AdminTabBar({super.key});

  @override
  Widget build(BuildContext context) {
    return GlassTabScaffold(
      items: const [
        GlassTabItem(icon: CupertinoIcons.house, label: 'Início'),
        GlassTabItem(icon: CupertinoIcons.person_2, label: 'Usuários'),
        GlassTabItem(icon: CupertinoIcons.bag, label: 'Loja'),
        GlassTabItem(icon: CupertinoIcons.gauge, label: 'Totem'),
        GlassTabItem(icon: CupertinoIcons.gear, label: 'Ajustes'),
      ],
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
