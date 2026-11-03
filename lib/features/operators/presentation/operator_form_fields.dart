import 'package:conecta/core/presentation/components/error_message.dart';
import 'package:conecta/features/operators/presentation/operator_registration_cubit.dart';
import 'package:conecta/features/operators/presentation/operator_registration_state.dart';
import 'package:flutter/cupertino.dart';

class OperatorFormFields extends StatelessWidget {
  const OperatorFormFields({
    required this.state,
    required this.cubit,
    super.key,
  });

  final OperatorRegistrationState state;
  final OperatorRegistrationCubit cubit;

  @override
  Widget build(BuildContext context) {
    return Column(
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
            _Field(label: 'CPF', value: state.cpf, onChanged: cubit.enterCpf),
          ],
        ),
        for (final error in [
          ?state.usernameError,
          ?state.nameError,
          ?state.cpfError,
          ?state.errorMessage,
        ])
          ErrorMessage(error),
      ],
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
