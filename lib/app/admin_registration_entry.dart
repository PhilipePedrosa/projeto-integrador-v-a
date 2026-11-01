import 'package:conecta/app/app_dependencies.dart';
import 'package:conecta/app/routes.dart';
import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/access/domain/sign_out.dart';
import 'package:conecta/features/operators/domain/register_operator.dart';
import 'package:conecta/features/operators/presentation/admin_registration_page.dart';
import 'package:conecta/features/operators/presentation/operator_registration_cubit.dart';
import 'package:conecta/features/operators/presentation/temporary_password_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AdminRegistrationEntry extends StatelessWidget {
  const AdminRegistrationEntry({super.key});

  @override
  Widget build(BuildContext context) {
    final dependencies = context.read<AppDependencies>();

    return BlocProvider(
      create: (_) => OperatorRegistrationCubit(
        registerOperator: RegisterOperator(dependencies.operatorRepository),
        role: Role.admin,
      ),
      child: AdminRegistrationPage(
        onRegistered: (password) => Navigator.of(context).push(
          CupertinoPageRoute<void>(
            builder: (_) => TemporaryPasswordPage(
              password: password,
              onDone: () => _signOut(context, dependencies),
            ),
          ),
        ),
        onSignOut: () => _signOut(context, dependencies),
      ),
    );
  }

  static Future<void> _signOut(
    BuildContext context,
    AppDependencies dependencies,
  ) async {
    final navigator = Navigator.of(context);

    try {
      await SignOut(
        dependencies.authRepository,
        dependencies.credentialVault,
        dependencies.localCache,
      ).execute();
    } finally {
      await navigator.pushNamedAndRemoveUntil(Routes.signIn, (_) => false);
    }
  }
}
