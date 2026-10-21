import 'package:conecta/core/domain/session.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/customer_account/presentation/sign_up_cubit.dart';
import 'package:conecta/features/customer_account/presentation/sign_up_state.dart';
import 'package:conecta/features/customer_account/presentation/terms_sheet.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SignUpPage extends StatelessWidget {
  const SignUpPage({required this.onSignedUp, super.key});

  final ValueChanged<Session> onSignedUp;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SignUpCubit, SignUpState>(
      listenWhen: (previous, current) => previous.session != current.session,
      listener: (context, state) => onSignedUp(state.session!),
      builder: (context, state) {
        final cubit = context.read<SignUpCubit>();

        return CupertinoPageScaffold(
          navigationBar: CupertinoNavigationBar(
            middle: const Text('Criar conta'),
            leading: state.step == SignUpStep.document
                ? null
                : CupertinoNavigationBarBackButton(onPressed: cubit.goBack),
          ),
          child: SafeArea(
            child: Column(
              children: [
                _ProgressBar(state: state),
                Expanded(
                  child: ListView(
                    children: [
                      ..._stepSections(state, cubit, context),
                      if (state.errorMessage case final message?)
                        _ErrorMessage(message),
                    ],
                  ),
                ),
                _FixedButton(state: state, cubit: cubit),
              ],
            ),
          ),
        );
      },
    );
  }

  List<Widget> _stepSections(
    SignUpState state,
    SignUpCubit cubit,
    BuildContext context,
  ) {
    return switch (state.step) {
      SignUpStep.document => [
        _Section(
          header: 'Pessoa física',
          children: [
            _Field(
              label: 'CPF',
              placeholder: '000.000.000-00',
              initialValue: state.fields.cpf,
              onChanged: cubit.enterDocument,
            ),
          ],
        ),
      ],
      SignUpStep.personalData => [
        _Section(
          header: 'Dados pessoais',
          children: [
            _Field(
              label: 'Nome',
              initialValue: state.fields.name,
              onChanged: cubit.enterName,
            ),
            _Field(
              label: 'Sobrenome',
              initialValue: state.fields.lastName,
              onChanged: cubit.enterLastName,
            ),
          ],
        ),
      ],
      SignUpStep.contact => [
        _Section(
          header: 'Contato',
          children: [
            _Field(
              label: 'Telefone',
              placeholder: '(62) 99999-9999',
              initialValue: state.fields.phone,
              keyboardType: TextInputType.phone,
              onChanged: cubit.enterPhone,
            ),
            _Field(
              label: 'E-mail',
              initialValue: state.fields.email,
              keyboardType: TextInputType.emailAddress,
              onChanged: cubit.enterEmail,
            ),
          ],
        ),
      ],
      SignUpStep.address => [_AddressSection(state: state, cubit: cubit)],
      SignUpStep.password => [
        _Section(
          header: 'Senha',
          children: [
            _Field(
              label: 'Senha',
              placeholder: '6 números',
              initialValue: state.fields.password,
              keyboardType: TextInputType.number,
              obscureText: true,
              onChanged: cubit.enterPassword,
            ),
          ],
        ),
        _Section(
          children: [
            _Field(
              label: 'Confirmação',
              initialValue: state.fields.confirmation,
              keyboardType: TextInputType.number,
              obscureText: true,
              onChanged: cubit.enterConfirmation,
            ),
          ],
        ),
        _Section(
          children: [
            _CheckRow(
              label: 'Li e aceito os termos',
              value: state.termsAccepted,
              onChanged: cubit.setTermsAccepted,
              trailing: CupertinoButton(
                padding: EdgeInsets.zero,
                minimumSize: const Size.square(48),
                onPressed: () => showTermsSheet(context),
                child: const Text('Ver termos'),
              ),
            ),
            _CheckRow(
              label: 'Quero receber promoções',
              value: state.marketingConsent,
              onChanged: cubit.setMarketingConsent,
            ),
          ],
        ),
      ],
    };
  }
}

class _AddressSection extends StatelessWidget {
  const _AddressSection({required this.state, required this.cubit});

  final SignUpState state;
  final SignUpCubit cubit;

  @override
  Widget build(BuildContext context) {
    final address = state.fields.address;

    return _Section(
      header: 'Endereço',
      children: [
        _Field(
          label: 'CEP',
          placeholder: '00000-000',
          initialValue: state.fields.postalCode,
          keyboardType: TextInputType.number,
          onChanged: cubit.enterPostalCode,
        ),
        if (state.isBusy)
          const CupertinoFormRow(child: CupertinoActivityIndicator()),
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
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.children, this.header});

  final String? header;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return CupertinoFormSection.insetGrouped(
      header: header == null ? null : Text(header!),
      children: children,
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.initialValue,
    required this.onChanged,
    this.placeholder,
    this.keyboardType = TextInputType.text,
    this.obscureText = false,
    super.key,
  });

  final String label;
  final String initialValue;
  final ValueChanged<String> onChanged;
  final String? placeholder;
  final TextInputType keyboardType;
  final bool obscureText;

  @override
  Widget build(BuildContext context) {
    return CupertinoTextFormFieldRow(
      prefix: Text(label),
      placeholder: placeholder,
      initialValue: initialValue,
      keyboardType: keyboardType,
      obscureText: obscureText,
      textAlign: TextAlign.end,
      onChanged: onChanged,
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.label,
    required this.value,
    required this.onChanged,
    this.trailing,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return CupertinoListTile(
      leadingSize: 48,
      leading: CupertinoCheckbox(
        value: value,
        semanticLabel: label,
        tapTargetSize: const Size.square(48),
        onChanged: (checked) => onChanged(checked ?? false),
      ),
      title: Text(label),
      trailing: trailing,
      onTap: () => onChanged(!value),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.state});

  final SignUpState state;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Etapa ${state.step.index + 1} de ${SignUpStep.values.length}',
      child: Container(
        height: 4,
        color: CupertinoColors.systemGrey5.resolveFrom(context),
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: state.progress,
          child: ColoredBox(color: CupertinoTheme.of(context).primaryColor),
        ),
      ),
    );
  }
}

class _ErrorMessage extends StatelessWidget {
  const _ErrorMessage(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 36),
      child: Text(
        message,
        style: TextStyle(color: ConectaTheme.errorColor.resolveFrom(context)),
      ),
    );
  }
}

class _FixedButton extends StatelessWidget {
  const _FixedButton({required this.state, required this.cubit});

  final SignUpState state;
  final SignUpCubit cubit;

  @override
  Widget build(BuildContext context) {
    final enabled = !state.isBusy && (!state.isLastStep || state.termsAccepted);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: SizedBox(
        width: double.infinity,
        child: CupertinoButton.filled(
          onPressed: enabled
              ? (state.isLastStep
                    ? cubit.createAccount
                    : cubit.continueToNextStep)
              : null,
          child: Text(state.isLastStep ? 'Criar conta' : 'Continuar'),
        ),
      ),
    );
  }
}
