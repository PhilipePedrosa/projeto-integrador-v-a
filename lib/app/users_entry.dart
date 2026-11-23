import 'package:conecta/app/app_dependencies.dart';
import 'package:conecta/features/operators/domain/manage_operators.dart';
import 'package:conecta/features/operators/domain/operator.dart';
import 'package:conecta/features/operators/domain/register_operator.dart';
import 'package:conecta/features/operators/presentation/operator_detail_cubit.dart';
import 'package:conecta/features/operators/presentation/operator_detail_page.dart';
import 'package:conecta/features/operators/presentation/operator_edit_cubit.dart';
import 'package:conecta/features/operators/presentation/operator_edit_page.dart';
import 'package:conecta/features/operators/presentation/operator_registration_cubit.dart';
import 'package:conecta/features/operators/presentation/operator_registration_page.dart';
import 'package:conecta/features/operators/presentation/temporary_password_page.dart';
import 'package:conecta/features/operators/presentation/users_cubit.dart';
import 'package:conecta/features/operators/presentation/users_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class UsersEntry extends StatelessWidget {
  const UsersEntry({super.key});

  @override
  Widget build(BuildContext context) {
    final dependencies = context.read<AppDependencies>();
    final manageOperators = ManageOperators(dependencies.operatorRepository);

    return BlocProvider(
      create: (_) => UsersCubit(manageOperators: manageOperators)..load(),
      child: Builder(
        builder: (context) {
          final users = context.read<UsersCubit>();

          return UsersPage(
            onAdd: () => _openRegistration(context, dependencies, users),
            onOpen: (operator) =>
                _openDetail(context, manageOperators, operator, users),
          );
        },
      ),
    );
  }

  static Future<void> _openRegistration(
    BuildContext context,
    AppDependencies dependencies,
    UsersCubit users,
  ) async {
    final navigator = Navigator.of(context);

    await navigator.push(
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
    await users.load();
  }

  static Future<void> _openDetail(
    BuildContext context,
    ManageOperators manageOperators,
    Operator operator,
    UsersCubit users,
  ) async {
    final navigator = Navigator.of(context);

    await navigator.push(
      CupertinoPageRoute<void>(
        builder: (_) => BlocProvider(
          create: (_) => OperatorDetailCubit(
            manageOperators: manageOperators,
            operator: operator,
          ),
          child: Builder(
            builder: (context) => OperatorDetailPage(
              onEdit: (operator) => _openEdition(
                navigator,
                manageOperators,
                operator,
                context.read<OperatorDetailCubit>(),
              ),
              onPasswordReset: (password) => navigator.push(
                CupertinoPageRoute<void>(
                  builder: (_) => TemporaryPasswordPage(
                    password: password,
                    instruction: TemporaryPasswordPage.afterReset,
                    onDone: navigator.pop,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await users.load();
  }

  static void _openEdition(
    NavigatorState navigator,
    ManageOperators manageOperators,
    Operator operator,
    OperatorDetailCubit detail,
  ) {
    navigator.push(
      CupertinoPageRoute<void>(
        builder: (_) => BlocProvider(
          create: (_) => OperatorEditCubit(
            manageOperators: manageOperators,
            operator: operator,
          ),
          child: OperatorEditPage(
            onSaved: (operator) {
              detail.show(operator);
              navigator.pop();
            },
          ),
        ),
      ),
    );
  }
}
