import 'package:conecta/app/customer_tab_bar.dart';
import 'package:conecta/app/sign_up_entry.dart';
import 'package:conecta/features/access/domain/auth_repository.dart';
import 'package:conecta/features/access/domain/sign_in.dart';
import 'package:conecta/features/access/presentation/sign_in_cubit.dart';
import 'package:conecta/features/access/presentation/sign_in_page.dart';
import 'package:conecta/features/customer_account/domain/customer_repository.dart';
import 'package:conecta/features/customer_account/domain/postal_code_lookup.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SignInEntry extends StatelessWidget {
  const SignInEntry({
    required this.authRepository,
    required this.customerRepository,
    required this.postalCodeLookup,
    super.key,
  });

  final AuthRepository authRepository;
  final CustomerRepository customerRepository;
  final PostalCodeLookup postalCodeLookup;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SignInCubit(signIn: SignIn(authRepository)),
      child: SignInPage(
        onSignedIn: (_) => Navigator.of(context).pushAndRemoveUntil(
          CupertinoPageRoute<void>(builder: (_) => const CustomerTabBar()),
          (_) => false,
        ),
        onCreateAccount: () => Navigator.of(context).push(
          CupertinoPageRoute<void>(
            builder: (_) => SignUpEntry(
              customerRepository: customerRepository,
              postalCodeLookup: postalCodeLookup,
            ),
          ),
        ),
      ),
    );
  }
}
