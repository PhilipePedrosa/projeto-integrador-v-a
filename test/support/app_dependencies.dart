import 'package:conecta/app/app_dependencies.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'access_fakes.dart';
import 'customer_account_fakes.dart';

AppDependencies fakeDependencies({
  FakeAuthRepository? authRepository,
  FakeCustomerRepository? customerRepository,
}) {
  return AppDependencies(
    authRepository: authRepository ?? FakeAuthRepository(),
    customerRepository: customerRepository ?? FakeCustomerRepository(),
    postalCodeLookup: FakePostalCodeLookup(),
  );
}

Widget withDependencies(AppDependencies dependencies, Widget child) {
  return RepositoryProvider.value(value: dependencies, child: child);
}
