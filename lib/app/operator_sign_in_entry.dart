import 'package:conecta/app/app_dependencies.dart';
import 'package:conecta/app/routes.dart';
import 'package:conecta/features/access/domain/sign_in.dart';
import 'package:conecta/features/access/presentation/operator_sign_in_cubit.dart';
import 'package:conecta/features/access/presentation/operator_sign_in_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class OperatorSignInEntry extends StatelessWidget {
  const OperatorSignInEntry({super.key});

  @override
  Widget build(BuildContext context) {
    final dependencies = context.read<AppDependencies>();

    return BlocProvider(
      create: (_) => OperatorSignInCubit(
        signIn: SignIn(
          dependencies.authRepository,
          dependencies.stationNetworkVerifier,
          dependencies.credentialVault,
        ),
      ),
      child: OperatorSignInPage(
        onSignedIn: (session) =>
            Navigator.of(context)
                .pushNamedAndRemoveUntil(homeRoute(session.role), (_) => false),
      ),
    );
  }
}
