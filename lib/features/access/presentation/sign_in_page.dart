import 'package:conecta/core/domain/session.dart';
import 'package:conecta/core/presentation/components/brand_logo.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/access/presentation/sign_in_cubit.dart';
import 'package:conecta/features/access/presentation/sign_in_state.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SignInPage extends StatelessWidget {
  const SignInPage({
    required this.onSignedIn,
    required this.onCreateAccount,
    super.key,
  });

  final ValueChanged<Session> onSignedIn;
  final VoidCallback onCreateAccount;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SignInCubit, SignInState>(
      listenWhen: (previous, current) => previous.session != current.session,
      listener: (context, state) => onSignedIn(state.session!),
      builder: (context, state) {
        final cubit = context.read<SignInCubit>();

        return CupertinoPageScaffold(
          child: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    children: [
                      const Center(child: BrandLogo(width: 180)),
                      const SizedBox(height: 24),
                      CupertinoFormSection.insetGrouped(
                        children: [
                          CupertinoTextFormFieldRow(
                            prefix: const Text('CPF ou CNPJ'),
                            initialValue: state.identifier,
                            textAlign: TextAlign.end,
                            onChanged: cubit.enterIdentifier,
                          ),
                        ],
                      ),
                      if (state.identifierError case final error?)
                        _ErrorMessage(error),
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
                      for (final error in [
                        ?state.passwordError,
                        ?state.errorMessage,
                      ])
                        _ErrorMessage(error),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: CupertinoButton.filled(
                          onPressed: state.isBusy ? null : cubit.signIn,
                          child: const Text('Entrar'),
                        ),
                      ),
                      CupertinoButton(
                        minimumSize: const Size.square(48),
                        onPressed: onCreateAccount,
                        child: const Text('Criar conta'),
                      ),
                    ],
                  ),
                ),
                if (state.networkProof != null)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: CupertinoSlidingSegmentedControl<AccessMode>(
                      groupValue: state.accessMode,
                      onValueChanged: (mode) => cubit.chooseAccess(mode!),
                      children: const {
                        AccessMode.customer: _Segment('Cliente'),
                        AccessMode.operator: _Segment('Operador'),
                      },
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

class _Segment extends StatelessWidget {
  const _Segment(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: 48, child: Center(child: Text(label)));
  }
}
