import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/core/presentation/components/error_message.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/customer_account/domain/profile_repository.dart';
import 'package:conecta/features/customer_account/presentation/profile_edit_cubit.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ProfileEditPage extends StatelessWidget {
  const ProfileEditPage({required this.onSaved, super.key});

  final ValueChanged<SaveOutcome> onSaved;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ProfileEditCubit>();
    final account = cubit.account;
    final profile = account.profile;

    return BlocConsumer<ProfileEditCubit, ProfileEditState>(
      listenWhen: (previous, current) =>
          previous.outcome == null && current.outcome != null,
      listener: (context, state) => onSaved(state.outcome!),
      builder: (context, state) {
        final fields = state.fields;
        final address = fields.address;

        return CupertinoPageScaffold(
          backgroundColor: CupertinoColors.systemGroupedBackground,
          navigationBar: const ConectaNavigationBar(title: 'Editar dados'),
          child: SafeArea(
            child: ListView(
              children: [
                CupertinoFormSection.insetGrouped(
                  header: _Header(
                    account.isCompany ? 'Empresa' : 'Dados pessoais',
                  ),
                  children: [
                    CupertinoFormRow(
                      prefix: Text(account.isCompany ? 'CNPJ' : 'CPF'),
                      child: Text(account.document.formatted()),
                    ),
                    if (account.isCompany) ...[
                      CupertinoFormRow(
                        prefix: const Text('Razão social'),
                        child: Text(
                          profile.legalName!,
                          textAlign: TextAlign.end,
                        ),
                      ),
                    ] else ...[
                      _Field(
                        label: 'Nome',
                        initialValue: fields.name,
                        onChanged: cubit.enterName,
                      ),
                      _Field(
                        label: 'Sobrenome',
                        initialValue: fields.lastName,
                        onChanged: cubit.enterLastName,
                      ),
                    ],
                  ],
                ),
                CupertinoFormSection.insetGrouped(
                  header: _Header('Contato'),
                  children: [
                    _Field(
                      label: 'Telefone',
                      initialValue: fields.phone,
                      keyboardType: TextInputType.phone,
                      onChanged: cubit.enterPhone,
                    ),
                    _Field(
                      label: 'E-mail',
                      initialValue: fields.email,
                      keyboardType: TextInputType.emailAddress,
                      onChanged: cubit.enterEmail,
                    ),
                  ],
                ),
                CupertinoFormSection.insetGrouped(
                  header: _Header('Endereço'),
                  children: [
                    _Field(
                      label: 'CEP',
                      initialValue: fields.postalCode,
                      keyboardType: TextInputType.number,
                      onChanged: cubit.enterPostalCode,
                    ),
                    if (address != null) ...[
                      _Field(
                        key: ValueKey('street ${address.postalCode}'),
                        label: 'Logradouro',
                        initialValue: address.street,
                        onChanged: cubit.enterStreet,
                      ),
                      _Field(
                        key: ValueKey('district ${address.postalCode}'),
                        label: 'Bairro',
                        initialValue: address.district,
                        onChanged: cubit.enterDistrict,
                      ),
                      CupertinoFormRow(
                        prefix: const Text('Cidade'),
                        child: Text(address.city),
                      ),
                      CupertinoFormRow(
                        prefix: const Text('UF'),
                        child: Text(address.state),
                      ),
                    ],
                  ],
                ),
                if (state.errorMessage case final error?) ErrorMessage(error),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                  child: CupertinoButton.filled(
                    onPressed: state.isBusy ? null : cubit.save,
                    child: const Text('Salvar'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.initialValue,
    required this.onChanged,
    this.keyboardType = TextInputType.text,
    super.key,
  });

  final String label;
  final String initialValue;
  final ValueChanged<String> onChanged;
  final TextInputType keyboardType;

  @override
  Widget build(BuildContext context) {
    return CupertinoTextFormFieldRow(
      prefix: Text(label),
      initialValue: initialValue,
      keyboardType: keyboardType,
      padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 12),
      textAlign: TextAlign.end,
      onChanged: onChanged,
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 13,
        color: ConectaTheme.secondaryTextColor.resolveFrom(context),
      ),
    );
  }
}
