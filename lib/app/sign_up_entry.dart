import 'package:conecta/app/customer_tab_bar.dart';
import 'package:conecta/features/customer_account/domain/customer_repository.dart';
import 'package:conecta/features/customer_account/domain/postal_code_lookup.dart';
import 'package:conecta/features/customer_account/domain/register_customer.dart';
import 'package:conecta/features/customer_account/presentation/sign_up_cubit.dart';
import 'package:conecta/features/customer_account/presentation/sign_up_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SignUpEntry extends StatelessWidget {
  const SignUpEntry({
    required this.customerRepository,
    required this.postalCodeLookup,
    super.key,
  });

  final CustomerRepository customerRepository;
  final PostalCodeLookup postalCodeLookup;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SignUpCubit(
        registerCustomer: RegisterCustomer(customerRepository),
        postalCodeLookup: postalCodeLookup,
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
