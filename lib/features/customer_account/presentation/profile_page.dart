import 'package:conecta/core/presentation/components/bar_button.dart';
import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/core/presentation/components/confirmation_dialog.dart';
import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/customer_account/domain/customer_account.dart';
import 'package:conecta/features/customer_account/presentation/account_cubit.dart';
import 'package:conecta/features/customer_account/presentation/marketing_consent_cubit.dart';
import 'package:conecta/features/customer_account/presentation/profile_cubit.dart';
import 'package:conecta/features/customer_account/presentation/profile_state.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({
    required this.onSignedOut,
    required this.onEdit,
    super.key,
  });

  final VoidCallback onSignedOut;
  final ValueChanged<CustomerAccount> onEdit;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProfileCubit, ProfileState>(
      listenWhen: (previous, current) => current.signedOut,
      listener: (context, state) => onSignedOut(),
      builder: (context, state) {
        final account = context.watch<AccountCubit>().state.account;

        return CupertinoPageScaffold(
          backgroundColor: CupertinoColors.systemGroupedBackground,
          navigationBar: ConectaNavigationBar(
            title: 'Perfil',
            actions: [
              if (account != null)
                BarButton.text('Editar', onPressed: () => onEdit(account)),
            ],
          ),
          child: SafeArea(
            child: ListView(
              children: [
                if (account != null) ...[
                  _Header(account),
                  _RegistrationData(account),
                ],
                const _MarketingConsent(),
                CupertinoListSection.insetGrouped(
                  children: [
                    CupertinoButton(
                      minimumSize: const Size.square(48),
                      onPressed: state.isBusy
                          ? null
                          : context.read<ProfileCubit>().signOut,
                      child: Text(
                        'Sair',
                        style: TextStyle(
                          color: ConectaTheme.errorColor.resolveFrom(context),
                        ),
                      ),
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

class _Header extends StatelessWidget {
  const _Header(this.account);

  final CustomerAccount account;

  @override
  Widget build(BuildContext context) {
    final textTheme = CupertinoTheme.of(context).textTheme;
    final secondary = TextStyle(
      color: ConectaTheme.secondaryTextColor.resolveFrom(context),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            account.displayName,
            style: textTheme.navTitleTextStyle.copyWith(fontSize: 22),
          ),
          if (account.isCompany)
            Text(account.profile.legalName!, style: secondary),
          Text(
            'Pontuando desde ${formatLongDate(account.customerSince.toLocal())}',
            style: secondary,
          ),
        ],
      ),
    );
  }
}

class _RegistrationData extends StatelessWidget {
  const _RegistrationData(this.account);

  final CustomerAccount account;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AccountCubit>().state;
    final profile = account.profile;
    final address = profile.address!;
    final synchronizedAt = state.lastSynchronizedAt;

    return CupertinoListSection.insetGrouped(
      header: const Text('Dados cadastrais'),
      footer: state.pendingChanges == 0
          ? null
          : Text(
              'A alteração vai ser enviada quando a conexão voltar.'
              '${synchronizedAt == null ? '' : ' Última sincronização em '
                        '${formatDateTime(synchronizedAt.toLocal())}.'}',
              style: TextStyle(
                color: ConectaTheme.secondaryTextColor.resolveFrom(context),
              ),
            ),
      children: [
        _Row(
          label: account.isCompany ? 'CNPJ' : 'CPF',
          value: account.document.formatted(),
        ),
        _Row(label: 'Telefone', value: formatPhone(profile.phone!)),
        _Row(label: 'E-mail', value: profile.email!),
        _Row(
          label: 'Endereço',
          value:
              '${address.street}, ${address.district}, ${address.city}, '
              '${address.state}, ${formatPostalCode(address.postalCode)}',
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return CupertinoListTile(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      title: Text(label),
      subtitle: Text(
        value,
        maxLines: 3,
        style: TextStyle(
          color: ConectaTheme.secondaryTextColor.resolveFrom(context),
        ),
      ),
    );
  }
}
