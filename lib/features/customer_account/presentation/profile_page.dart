import 'package:conecta/core/presentation/components/confirmation_dialog.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/customer_account/presentation/marketing_consent_cubit.dart';
import 'package:conecta/features/customer_account/presentation/profile_cubit.dart';
import 'package:conecta/features/customer_account/presentation/profile_state.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({required this.onSignedOut, super.key});

  final VoidCallback onSignedOut;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProfileCubit, ProfileState>(
      listenWhen: (previous, current) => current.signedOut,
      listener: (context, state) => onSignedOut(),
      builder: (context, state) {
        return CupertinoPageScaffold(
          navigationBar: const CupertinoNavigationBar(middle: Text('Perfil')),
          child: SafeArea(
            child: ListView(
              children: [
                const _MarketingConsent(),
                CupertinoListSection.insetGrouped(
                  children: [
                    CupertinoButton(
                      minimumSize: const Size.square(48),
                      onPressed: state.isBusy
                          ? null
                          : context.read<ProfileCubit>().signOut,
                      child: const Text('Sair'),
                    ),
                  ],
                ),
                CupertinoListSection.insetGrouped(
                  children: [
                    CupertinoButton(
                      minimumSize: const Size.square(48),
                      onPressed: state.isBusy
                          ? null
                          : () => _confirmDeletion(context),
                      child: Text(
                        'Excluir conta',
                        style: TextStyle(
                          color: ConectaTheme.errorColor.resolveFrom(context),
                        ),
                      ),
                    ),
                  ],
                ),
                if (state.errorMessage case final message?)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 36),
                    child: Text(
                      message,
                      style: TextStyle(
                        color: ConectaTheme.errorColor.resolveFrom(context),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  static Future<void> _confirmDeletion(BuildContext context) async {
    final cubit = context.read<ProfileCubit>();
    final confirmed = await showConfirmation(
      context,
      title: 'Excluir conta?',
      content:
          'Os seus pontos, a sua litragem e os seus descontos serão apagados '
          'de forma definitiva. Essa ação não pode ser desfeita.',
      cancelLabel: 'Cancelar',
      confirmLabel: 'Excluir',
      destructive: true,
    );

    if (confirmed) {
      await cubit.deleteAccount();
    }
  }
}

class _MarketingConsent extends StatelessWidget {
  const _MarketingConsent();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MarketingConsentCubit>().state;
    final granted = state.granted;

    return CupertinoListSection.insetGrouped(
      footer: Text(
        state.errorMessage ??
            'O posto pode usar os seus dados para enviar promoções. Você pode '
                'mudar essa escolha quando quiser.',
        style: TextStyle(
          color: state.errorMessage == null
              ? ConectaTheme.secondaryTextColor.resolveFrom(context)
              : ConectaTheme.errorColor.resolveFrom(context),
        ),
      ),
      children: [
        CupertinoListTile(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          title: const Text('Receber promoções'),
          trailing: CupertinoSwitch(
            value: granted ?? false,
            onChanged: granted == null || state.isBusy
                ? null
                : (value) => context.read<MarketingConsentCubit>().change(
                    granted: value,
                  ),
          ),
        ),
      ],
    );
  }
}
