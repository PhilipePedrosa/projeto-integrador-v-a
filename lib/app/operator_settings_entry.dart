import 'package:conecta/app/app_dependencies.dart';
import 'package:conecta/app/routes.dart';
import 'package:conecta/features/access/domain/sign_out.dart';
import 'package:conecta/features/access/presentation/settings_page.dart';
import 'package:conecta/features/access/presentation/sign_out_cubit.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class OperatorSettingsEntry extends StatelessWidget {
  const OperatorSettingsEntry({super.key});

  @override
  Widget build(BuildContext context) {
    final dependencies = context.read<AppDependencies>();

    return BlocProvider(
      create: (_) => SignOutCubit(
        signOut: SignOut(
          dependencies.authRepository,
          dependencies.credentialVault,
          dependencies.localCache,
        ),
      ),
      child: SettingsPage(
        onSignedOut: () => Navigator.of(
          context,
          rootNavigator: true,
        ).pushNamedAndRemoveUntil(Routes.signIn, (_) => false),
      ),
    );
  }
}
