import 'package:conecta/app/app_dependencies.dart';
import 'package:conecta/app/routes.dart';
import 'package:conecta/features/access/domain/change_temporary_password.dart';
import 'package:conecta/features/access/presentation/change_password_cubit.dart';
import 'package:conecta/features/access/presentation/change_password_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ChangePasswordEntry extends StatelessWidget {
  const ChangePasswordEntry({super.key});

  @override
  Widget build(BuildContext context) {
    final dependencies = context.read<AppDependencies>();

    return BlocProvider(
      create: (_) => ChangePasswordCubit(
        changePassword: ChangeTemporaryPassword(dependencies.authRepository),
      ),
      child: ChangePasswordPage(
        onChanged: (session) =>
            Navigator.of(context)
                .pushNamedAndRemoveUntil(homeRoute(session.role), (_) => false),
      ),
    );
  }
}
