import 'package:conecta/app/app_dependencies.dart';
import 'package:conecta/app/routes.dart';
import 'package:conecta/features/access/domain/check_station_network.dart';
import 'package:conecta/features/access/domain/sign_in.dart';
import 'package:conecta/features/access/presentation/sign_in_cubit.dart';
import 'package:conecta/features/access/presentation/sign_in_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SignInEntry extends StatelessWidget {
  const SignInEntry({super.key});

  @override
  Widget build(BuildContext context) {
    final dependencies = context.read<AppDependencies>();

    return BlocProvider(
      create: (_) => SignInCubit(
        signIn: SignIn(dependencies.authRepository),
        checkStationNetwork: CheckStationNetwork(
          dependencies.stationNetworkVerifier,
        ),
      )..checkStationNetwork(),
      child: SignInPage(
        onSignedIn: (_) =>
            Navigator.of(context)
                .pushNamedAndRemoveUntil(Routes.customerHome, (_) => false),
        onCreateAccount: () => Navigator.of(context).pushNamed(Routes.signUp),
      ),
    );
  }
}
