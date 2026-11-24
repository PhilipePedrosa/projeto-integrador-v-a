import 'package:conecta/core/presentation/components/brand_logo.dart';
import 'package:conecta/core/presentation/components/error_message.dart';
import 'package:conecta/features/access/presentation/biometric_names.dart';
import 'package:conecta/features/access/presentation/sign_in_cubit.dart';
import 'package:conecta/features/access/presentation/sign_in_state.dart';
import 'package:conecta/features/access/presentation/signed_in_callback.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SignInPage extends StatelessWidget {
  const SignInPage({
    required this.onSignedIn,
    required this.onCreateAccount,
    required this.onOperatorSignIn,
    super.key,
  });

  final SignedInCallback onSignedIn;
  final VoidCallback onCreateAccount;
  final VoidCallback onOperatorSignIn;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SignInCubit, SignInState>(
      listenWhen: (previous, current) => previous.session != current.session,
      listener: (context, state) => onSignedIn(state.session!, state.login),
      builder: (context, state) {
        final cubit = context.read<SignInCubit>();
        final operator =
            state.operatorAccess && state.accessMode == AccessMode.operator;

        return CupertinoPageScaffold(
          backgroundColor: CupertinoColors.systemGroupedBackground,
          child: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    children: [
                      const Center(child: BrandLogo(width: 180)),
                      const SizedBox(height: 24),
                      if (operator)
                        _OperatorAccess(
                          state: state,
                          onOperatorSignIn: onOperatorSignIn,
                          onHotPetroMode: cubit.enterHotPetroMode,
                        )
                      else
                        ..._customerAccess(state, cubit),
                    ],
                  ),
                ),
                if (state.operatorAccess)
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

  List<Widget> _customerAccess(SignInState state, SignInCubit cubit) {
    return [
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
      if (state.identifierError case final error?) ErrorMessage(error),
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
      if (state.biometricKind case final kind?)
        CupertinoButton(
          minimumSize: const Size.square(48),
          onPressed: state.isBusy ? null : cubit.signInWithBiometrics,
          child: Text('Entrar com ${biometricName(kind)}'),
        ),
      CupertinoButton(
        minimumSize: const Size.square(48),
        onPressed: onCreateAccount,
        child: const Text('Criar conta'),
      ),
    ];
  }
}

class _OperatorAccess extends StatelessWidget {
  const _OperatorAccess({
    required this.state,
    required this.onOperatorSignIn,
    required this.onHotPetroMode,
  });

  final SignInState state;
  final VoidCallback onOperatorSignIn;
  final VoidCallback onHotPetroMode;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            height: 96,
            child: CupertinoButton.filled(
              onPressed: onOperatorSignIn,
              child: const Text('Entrar como operador'),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 96,
            child: CupertinoButton.tinted(
              onPressed: state.isBusy ? null : onHotPetroMode,
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [Text('Modo Hot Petro'), Text('Resgate de pontos')],
              ),
            ),
          ),
          if (state.errorMessage case final error?) ErrorMessage(error),
        ],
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
