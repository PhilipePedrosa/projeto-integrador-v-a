import 'package:conecta/app/profile_entry.dart';
import 'package:conecta/app/store_entry.dart';
import 'package:conecta/app/totem_entry.dart';
import 'package:conecta/app/wallet_entry.dart';
import 'package:conecta/core/presentation/components/glass_tab_scaffold.dart';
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
    return GlassTabScaffold(
      controller: _controller,
      items: const [
        GlassTabItem(icon: CupertinoIcons.creditcard, label: 'Saldo'),
        GlassTabItem(icon: CupertinoIcons.bag, label: 'Loja'),
        GlassTabItem(icon: CupertinoIcons.gauge, label: 'Totem'),
        GlassTabItem(icon: CupertinoIcons.person_crop_circle, label: 'Perfil'),
        GlassTabItem(icon: CupertinoIcons.gear, label: 'Ajustes'),
      ],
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
