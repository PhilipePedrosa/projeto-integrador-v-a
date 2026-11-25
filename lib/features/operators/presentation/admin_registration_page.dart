import 'package:conecta/core/presentation/components/bar_button.dart';
import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/features/operators/presentation/operator_form_fields.dart';
import 'package:conecta/features/operators/presentation/operator_registration_cubit.dart';
import 'package:conecta/features/operators/presentation/operator_registration_state.dart';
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
    return BlocConsumer<OperatorRegistrationCubit, OperatorRegistrationState>(
      listenWhen: (previous, current) =>
          previous.temporaryPassword != current.temporaryPassword,
      listener: (context, state) => onRegistered(state.temporaryPassword!),
      builder: (context, state) {
        final cubit = context.read<OperatorRegistrationCubit>();

        return CupertinoPageScaffold(
          navigationBar: ConectaNavigationBar(
            title: 'Cadastrar administrador',
            actions: [
              BarButton.text('Sair', onPressed: onSignOut, destructive: true),
            ],
          ),
          child: SafeArea(
            child: ListView(
              children: [
                OperatorFormFields(state: state, cubit: cubit),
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
