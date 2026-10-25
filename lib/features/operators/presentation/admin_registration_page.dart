import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/operators/presentation/admin_registration_cubit.dart';
import 'package:conecta/features/operators/presentation/admin_registration_state.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AdminRegistrationPage extends StatelessWidget {
  const AdminRegistrationPage({
    required this.onRegistered,
    required this.onSignOut,
    super.key,
  });

  final ValueChanged<String> onRegistered;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AdminRegistrationCubit, AdminRegistrationState>(
      listenWhen: (previous, current) =>
          previous.temporaryPassword != current.temporaryPassword,
      listener: (context, state) => onRegistered(state.temporaryPassword!),
      builder: (context, state) {
        final cubit = context.read<AdminRegistrationCubit>();

        return CupertinoPageScaffold(
          navigationBar: CupertinoNavigationBar(
            middle: const Text('Cadastrar administrador'),
            trailing: CupertinoButton(
              padding: EdgeInsets.zero,
              minimumSize: const Size.square(48),
              onPressed: onSignOut,
              child: const Text('Sair'),
            ),
          ),
          child: SafeArea(
            child: ListView(
              children: [
                CupertinoFormSection.insetGrouped(
                  children: [
                    _Field(
                      label: 'Usuário',
                      value: state.username,
                      onChanged: cubit.enterUsername,
                    ),
                    _Field(
                      label: 'Nome',
                      value: state.name,
                      onChanged: cubit.enterName,
                    ),
                    _Field(
                      label: 'CPF',
                      value: state.cpf,
                      onChanged: cubit.enterCpf,
                    ),
                  ],
                ),
                for (final error in [
                  ?state.usernameError,
                  ?state.nameError,
                  ?state.cpfError,
                  ?state.errorMessage,
                ])
                  _ErrorMessage(error),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: CupertinoButton.filled(
                    onPressed: state.isBusy ? null : cubit.register,
                    child: const Text('Cadastrar'),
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
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return CupertinoTextFormFieldRow(
      prefix: Text(label),
      padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 12),
      initialValue: value,
      autocorrect: false,
      textAlign: TextAlign.end,
      onChanged: onChanged,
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
