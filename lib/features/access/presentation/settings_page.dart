import 'package:conecta/features/access/domain/app_theme.dart';
import 'package:conecta/features/access/presentation/settings_cubit.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  static const _themeLabels = {
    AppTheme.automatic: 'Automático',
    AppTheme.light: 'Claro',
    AppTheme.dark: 'Escuro',
  };

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsCubit>();

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('Ajustes')),
      child: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                children: [
                  CupertinoListSection.insetGrouped(
                    header: const Text('Tema'),
                    children: [
                      for (final MapEntry(key: theme, value: label)
                          in _themeLabels.entries)
                        SizedBox(
                          height: 48,
                          child: CupertinoListTile(
                            title: Text(label),
                            trailing: settings.state == theme
                                ? const Icon(CupertinoIcons.check_mark)
                                : null,
                            onTap: () => settings.setTheme(theme),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            CupertinoButton(
              minimumSize: const Size.square(48),
              onPressed: () => _confirmDeveloperPage(context, settings),
              child: const Text('Desenvolvido por Philipe Pedrosa'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDeveloperPage(
    BuildContext context,
    SettingsCubit settings,
  ) async {
    final open = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Abrir no navegador?'),
        content: Text(
          'O link ${SettingsCubit.developerPage} será aberto no navegador.',
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Abrir'),
          ),
        ],
      ),
    );

    if (open ?? false) {
      await settings.openDeveloperPage();
    }
  }
}
