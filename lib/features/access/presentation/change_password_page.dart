import 'package:conecta/core/domain/session.dart';
import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/core/presentation/components/error_message.dart';
import 'package:conecta/features/access/presentation/change_password_cubit.dart';
import 'package:conecta/features/access/presentation/change_password_state.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ChangePasswordPage extends StatelessWidget {
  const ChangePasswordPage({required this.onChanged, super.key});

  final ValueChanged<Session> onChanged;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ChangePasswordCubit, ChangePasswordState>(
      listenWhen: (previous, current) => previous.session != current.session,
      listener: (context, state) => onChanged(state.session!),
      builder: (context, state) {
        final cubit = context.read<ChangePasswordCubit>();

        return CupertinoPageScaffold(
          backgroundColor: CupertinoColors.systemGroupedBackground,
          navigationBar: const ConectaNavigationBar(
            automaticallyImplyLeading: false,
            title: 'Trocar a senha',
          ),
          child: SafeArea(
            child: ListView(
              children: [
                _PasswordSection(
                  header: 'Troque a senha temporária para continuar.',
                  label: 'Nova senha',
                  initialValue: state.newPassword,
                  onChanged: cubit.enterNewPassword,
                ),
                if (state.newPasswordError case final error?)
                  ErrorMessage(error),
                _PasswordSection(
                  label: 'Confirmação',
                  initialValue: state.confirmation,
                  onChanged: cubit.enterConfirmation,
                ),
                for (final error in [
                  ?state.confirmationError,
                  ?state.errorMessage,
                ])
                  ErrorMessage(error),
                Padding(
                  padding: const EdgeInsets.all(16),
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

class _PasswordSection extends StatelessWidget {
  const _PasswordSection({
    required this.label,
    required this.initialValue,
    required this.onChanged,
    this.header,
  });

  final String label;
  final String initialValue;
  final ValueChanged<String> onChanged;
  final String? header;

  @override
  Widget build(BuildContext context) {
    return CupertinoFormSection.insetGrouped(
      header: header == null ? null : Text(header!),
      children: [
        CupertinoTextFormFieldRow(
          prefix: Text(label),
          placeholder: '6 números',
          initialValue: initialValue,
          keyboardType: TextInputType.number,
          obscureText: true,
          textAlign: TextAlign.end,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
