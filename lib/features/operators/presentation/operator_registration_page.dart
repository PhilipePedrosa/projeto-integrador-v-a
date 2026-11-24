import 'package:conecta/core/domain/role.dart';
import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/features/operators/presentation/operator_form_fields.dart';
import 'package:conecta/features/operators/presentation/operator_registration_cubit.dart';
import 'package:conecta/features/operators/presentation/operator_registration_state.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class OperatorRegistrationPage extends StatelessWidget {
  const OperatorRegistrationPage({required this.onRegistered, super.key});

  final ValueChanged<String> onRegistered;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<OperatorRegistrationCubit, OperatorRegistrationState>(
      listenWhen: (previous, current) =>
          previous.temporaryPassword != current.temporaryPassword,
      listener: (context, state) => onRegistered(state.temporaryPassword!),
      builder: (context, state) {
        final cubit = context.read<OperatorRegistrationCubit>();

        return CupertinoPageScaffold(
          navigationBar: const ConectaNavigationBar(title: 'Novo operador'),
          child: SafeArea(
            child: ListView(
              children: [
                OperatorFormFields(state: state, cubit: cubit),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: CupertinoSlidingSegmentedControl<Role>(
                    groupValue: state.role,
                    onValueChanged: (role) => cubit.chooseRole(role!),
                    children: const {
                      Role.attendant: _Segment('Frentista'),
                      Role.admin: _Segment('Administrador'),
                    },
                  ),
                ),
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

class _Segment extends StatelessWidget {
  const _Segment(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: 48, child: Center(child: Text(label)));
  }
}
