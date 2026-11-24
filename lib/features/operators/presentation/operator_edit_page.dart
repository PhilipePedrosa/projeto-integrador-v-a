import 'package:conecta/core/domain/role.dart';
import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/core/presentation/components/error_message.dart';
import 'package:conecta/features/operators/domain/operator.dart';
import 'package:conecta/features/operators/presentation/operator_edit_cubit.dart';
import 'package:conecta/features/operators/presentation/operator_edit_state.dart';
import 'package:conecta/features/operators/presentation/role_label.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class OperatorEditPage extends StatelessWidget {
  const OperatorEditPage({required this.onSaved, super.key});

  final ValueChanged<Operator> onSaved;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<OperatorEditCubit, OperatorEditState>(
      listenWhen: (previous, current) =>
          previous.saved == null && current.saved != null,
      listener: (context, state) => onSaved(state.saved!),
      builder: (context, state) {
        final cubit = context.read<OperatorEditCubit>();

        return CupertinoPageScaffold(
          backgroundColor: CupertinoColors.systemGroupedBackground,
          navigationBar: const ConectaNavigationBar(title: 'Editar operador'),
          child: SafeArea(
            child: ListView(
              children: [
                CupertinoFormSection.insetGrouped(
                  children: [
                    CupertinoTextFormFieldRow(
                      prefix: const Text('Nome'),
                      initialValue: state.name,
                      textAlign: TextAlign.end,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      onChanged: cubit.enterName,
                    ),
                  ],
                ),
                for (final error in [?state.nameError, ?state.errorMessage])
                  ErrorMessage(error),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: CupertinoSlidingSegmentedControl<Role>(
                    groupValue: state.role,
                    onValueChanged: (role) => cubit.chooseRole(role!),
                    children: {
                      for (final role in [Role.attendant, Role.admin])
                        role: SizedBox(
                          height: 48,
                          child: Center(child: Text(roleLabel(role))),
                        ),
                    },
                  ),
                ),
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
