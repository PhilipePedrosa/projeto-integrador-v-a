import 'package:conecta/app/app_dependencies.dart';
import 'package:conecta/features/operators/domain/register_operator.dart';
import 'package:conecta/features/operators/presentation/operator_registration_cubit.dart';
import 'package:conecta/features/operators/presentation/operator_registration_page.dart';
import 'package:conecta/features/operators/presentation/temporary_password_page.dart';
import 'package:conecta/features/operators/presentation/users_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class UsersEntry extends StatelessWidget {
  const UsersEntry({super.key});

  @override
  Widget build(BuildContext context) {
    final dependencies = context.read<AppDependencies>();

    return UsersPage(onAdd: () => _openRegistration(context, dependencies));
  }

  static void _openRegistration(
    BuildContext context,
    AppDependencies dependencies,
  ) {
    final navigator = Navigator.of(context);

    navigator.push(
      CupertinoPageRoute<void>(
        builder: (_) => BlocProvider(
          create: (_) => OperatorRegistrationCubit(
            registerOperator: RegisterOperator(dependencies.operatorRepository),
          ),
          child: OperatorRegistrationPage(
            onRegistered: (password) => navigator.push(
              CupertinoPageRoute<void>(
                builder: (_) => TemporaryPasswordPage(
                  password: password,
                  onDone: () => navigator.popUntil((route) => route.isFirst),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
