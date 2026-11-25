import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/core/presentation/components/confirmation_dialog.dart';
import 'package:conecta/core/presentation/components/error_message.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/access/domain/app_theme.dart';
import 'package:conecta/features/access/presentation/biometric_names.dart';
import 'package:conecta/features/access/presentation/biometric_setting_cubit.dart';
import 'package:conecta/features/access/presentation/settings_cubit.dart';
import 'package:conecta/features/access/presentation/sign_out_cubit.dart';
import 'package:conecta/features/access/presentation/sign_out_state.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({this.onSignedOut, super.key});

  final VoidCallback? onSignedOut;

  static const _themeLabels = {
    AppTheme.automatic: 'Automático',
    AppTheme.light: 'Claro',
    AppTheme.dark: 'Escuro',
  };

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsCubit>();

    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground,
      navigationBar: const ConectaNavigationBar(title: 'Ajustes'),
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
                        ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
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
                  const _BiometricSection(),
                  if (onSignedOut case final onSignedOut?)
                    _SignOutSection(onSignedOut: onSignedOut),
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
    final open = await showConfirmation(
      context,
      title: 'Abrir no navegador?',
      content:
          'O link ${SettingsCubit.developerPage} será aberto no navegador.',
      cancelLabel: 'Cancelar',
      confirmLabel: 'Abrir',
    );

    if (open) {
      await settings.openDeveloperPage();
    }
  }
}

class _BiometricSection extends StatefulWidget {
  const _BiometricSection();

  @override
  State<_BiometricSection> createState() => _BiometricSectionState();
}

class _BiometricSectionState extends State<_BiometricSection> {
  @override
  void initState() {
    super.initState();
    context.read<BiometricSettingCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    final setting = context.watch<BiometricSettingCubit>();
    final kind = setting.state.kind;

    if (kind == null) {
      return const SizedBox.shrink();
    }

    return CupertinoListSection.insetGrouped(
      header: const Text('Login'),
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: CupertinoListTile(
            title: Text('Entrar com ${biometricName(kind)}'),
            trailing: CupertinoSwitch(
              value: setting.state.enabled,
              onChanged: (enabled) => setting.setEnabled(enabled: enabled),
            ),
          ),
        ),
      ],
    );
  }
}

class _SignOutSection extends StatelessWidget {
  const _SignOutSection({required this.onSignedOut});

  final VoidCallback onSignedOut;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SignOutCubit, SignOutState>(
      listenWhen: (previous, current) => current.signedOut,
      listener: (context, state) => onSignedOut(),
      builder: (context, state) {
        return Column(
          children: [
            CupertinoListSection.insetGrouped(
              children: [
                CupertinoButton(
                  minimumSize: const Size.square(48),
                  onPressed: state.isBusy
                      ? null
                      : context.read<SignOutCubit>().signOut,
                  child: Text(
                    'Sair',
                    style: TextStyle(
                      color: ConectaTheme.errorColor.resolveFrom(context),
                    ),
                  ),
                ),
              ],
            ),
            if (state.errorMessage case final message?) ErrorMessage(message),
          ],
        );
      },
    );
  }
}
