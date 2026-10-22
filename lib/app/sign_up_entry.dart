import 'package:conecta/app/app_dependencies.dart';
import 'package:conecta/app/customer_tab_bar.dart';
import 'package:conecta/features/customer_account/domain/register_customer.dart';
import 'package:conecta/features/customer_account/presentation/sign_up_cubit.dart';
import 'package:conecta/features/customer_account/presentation/sign_up_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SignUpEntry extends StatelessWidget {
  const SignUpEntry({super.key});

  @override
  Widget build(BuildContext context) {
    final dependencies = context.read<AppDependencies>();

    return BlocProvider(
      create: (_) => SignUpCubit(
        registerCustomer: RegisterCustomer(dependencies.customerRepository),
        postalCodeLookup: dependencies.postalCodeLookup,
      ),
      child: SignUpPage(
        onSignedUp: (_) => Navigator.of(context).pushAndRemoveUntil(
          CupertinoPageRoute<void>(builder: (_) => const CustomerTabBar()),
          (_) => false,
        ),
      ),
    );
  }
}
