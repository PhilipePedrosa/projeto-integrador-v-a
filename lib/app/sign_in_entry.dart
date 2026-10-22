import 'package:conecta/app/app_dependencies.dart';
import 'package:conecta/app/customer_tab_bar.dart';
import 'package:conecta/app/sign_up_entry.dart';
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
      create: (_) => SignInCubit(signIn: SignIn(dependencies.authRepository)),
      child: SignInPage(
        onSignedIn: (_) => Navigator.of(context).pushAndRemoveUntil(
          CupertinoPageRoute<void>(builder: (_) => const CustomerTabBar()),
          (_) => false,
        ),
        onCreateAccount: () => Navigator.of(
          context,
        ).push(CupertinoPageRoute<void>(builder: (_) => const SignUpEntry())),
      ),
    );
  }
}
