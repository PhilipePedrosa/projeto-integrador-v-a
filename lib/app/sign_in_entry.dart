import 'package:conecta/app/app_dependencies.dart';
import 'package:conecta/app/routes.dart';
import 'package:conecta/app/signed_in_navigation.dart';
import 'package:conecta/features/access/domain/check_station_network.dart';
import 'package:conecta/features/access/domain/enter_hot_petro_mode.dart';
import 'package:conecta/features/access/domain/sign_in.dart';
import 'package:conecta/features/access/domain/sign_in_with_biometrics.dart';
import 'package:conecta/features/access/presentation/sign_in_cubit.dart';
import 'package:conecta/features/access/presentation/sign_in_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SignInEntry extends StatelessWidget {
  const SignInEntry({super.key});

  @override
  Widget build(BuildContext context) {
    final dependencies = context.read<AppDependencies>();

    final signIn = SignIn(
      dependencies.authRepository,
      dependencies.stationNetworkVerifier,
      dependencies.credentialVault,
    );

    return BlocProvider(
      create: (_) =>
          SignInCubit(
              signIn: signIn,
              enterHotPetroMode: EnterHotPetroMode(
                dependencies.authRepository,
                dependencies.stationNetworkVerifier,
              ),
              checkStationNetwork: CheckStationNetwork(
                dependencies.stationNetworkVerifier,
                dependencies.credentialVault,
              ),
              signInWithBiometrics: SignInWithBiometrics(
                signIn,
                dependencies.credentialVault,
                dependencies.biometricAuthenticator,
                dependencies.preferencesRepository,
              ),
            )
            ..checkStationNetwork()
            ..checkBiometrics(),
      child: SignInPage(
        onSignedIn: (session, login) =>
            openHomeAfterSignIn(context, dependencies, session, login),
        onCreateAccount: () => Navigator.of(context).pushNamed(Routes.signUp),
        onOperatorSignIn: () =>
            Navigator.of(context).pushNamed(Routes.operatorSignIn),
      ),
    );
  }
}
