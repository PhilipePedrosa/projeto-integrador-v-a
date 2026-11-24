import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/core/presentation/components/error_message.dart';
import 'package:conecta/features/access/presentation/operator_sign_in_cubit.dart';
import 'package:conecta/features/access/presentation/operator_sign_in_state.dart';
import 'package:conecta/features/access/presentation/signed_in_callback.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class OperatorSignInPage extends StatelessWidget {
  const OperatorSignInPage({required this.onSignedIn, super.key});

  final SignedInCallback onSignedIn;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<OperatorSignInCubit, OperatorSignInState>(
      listenWhen: (previous, current) => previous.session != current.session,
      listener: (context, state) => onSignedIn(state.session!, state.login),
      builder: (context, state) {
        final cubit = context.read<OperatorSignInCubit>();

        return CupertinoPageScaffold(
          backgroundColor: CupertinoColors.systemGroupedBackground,
          navigationBar: const ConectaNavigationBar(
            title: 'Entrar como operador',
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
