import 'package:conecta/app/profile_entry.dart';
import 'package:conecta/app/store_entry.dart';
import 'package:conecta/app/totem_entry.dart';
import 'package:conecta/app/wallet_entry.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/access/presentation/settings_page.dart';
import 'package:flutter/cupertino.dart';

class CustomerTabBar extends StatefulWidget {
  const CustomerTabBar({super.key});

  @override
  State<CustomerTabBar> createState() => _CustomerTabBarState();
}

class _CustomerTabBarState extends State<CustomerTabBar> {
  static const _storeTab = 1;

  final _controller = CupertinoTabController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoTabScaffold(
      controller: _controller,
      tabBar: CupertinoTabBar(
        iconSize: ConectaTheme.tabIconSize,
        inactiveColor: ConectaTheme.inactiveTabColor,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(CupertinoIcons.creditcard),
            label: 'Saldo',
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
            icon: Icon(CupertinoIcons.person_crop_circle),
            label: 'Perfil',
          ),
          BottomNavigationBarItem(
            icon: Icon(CupertinoIcons.gear),
            label: 'Ajustes',
          ),
        ],
      ),
      tabBuilder: (context, index) => switch (index) {
        _storeTab => const StoreEntry(),
        2 => const TotemEntry(),
        3 => const ProfileEntry(),
        4 => const SettingsPage(),
        _ => WalletEntry(onRedeem: () => _controller.index = _storeTab),
      },
    );
  }
}
