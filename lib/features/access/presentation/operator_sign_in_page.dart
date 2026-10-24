import 'package:conecta/core/domain/session.dart';
import 'package:conecta/features/access/presentation/error_message.dart';
import 'package:conecta/features/access/presentation/operator_sign_in_cubit.dart';
import 'package:conecta/features/access/presentation/operator_sign_in_state.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class OperatorSignInPage extends StatelessWidget {
  const OperatorSignInPage({required this.onSignedIn, super.key});

  final ValueChanged<Session> onSignedIn;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<OperatorSignInCubit, OperatorSignInState>(
      listenWhen: (previous, current) => previous.session != current.session,
      listener: (context, state) => onSignedIn(state.session!),
      builder: (context, state) {
        final cubit = context.read<OperatorSignInCubit>();

        return CupertinoPageScaffold(
          navigationBar: const CupertinoNavigationBar(
            middle: Text('Entrar como operador'),
          ),
          child: SafeArea(
            child: ListView(
              children: [
                CupertinoFormSection.insetGrouped(
                  children: [
                    CupertinoTextFormFieldRow(
                      prefix: const Text('Usuário'),
                      initialValue: state.username,
                      autocorrect: false,
                      textAlign: TextAlign.end,
                      onChanged: cubit.enterUsername,
                    ),
                  ],
                ),
                if (state.usernameError case final error?) ErrorMessage(error),
                CupertinoFormSection.insetGrouped(
                  children: [
                    CupertinoTextFormFieldRow(
                      prefix: const Text('Senha'),
                      initialValue: state.password,
                      keyboardType: TextInputType.number,
                      obscureText: true,
                      textAlign: TextAlign.end,
                      onChanged: cubit.enterPassword,
                    ),
                  ],
                ),
                for (final error in [?state.passwordError, ?state.errorMessage])
                  ErrorMessage(error),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: CupertinoButton.filled(
                    onPressed: state.isBusy ? null : cubit.signIn,
                    child: const Text('Entrar'),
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
