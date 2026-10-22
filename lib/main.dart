import 'package:conecta/app/app_dependencies.dart';
import 'package:conecta/app/conecta_app.dart';
import 'package:conecta/app/customer_tab_bar.dart';
import 'package:conecta/app/sign_in_entry.dart';
import 'package:conecta/features/access/data/supabase_auth_repository.dart';
import 'package:conecta/features/customer_account/data/supabase_customer_repository.dart';
import 'package:conecta/features/customer_account/data/via_cep_lookup.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: const String.fromEnvironment('SUPABASE_URL'),
    publishableKey: const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
  );

  final client = Supabase.instance.client;
  final dependencies = AppDependencies(
    authRepository: SupabaseAuthRepository(client),
    customerRepository: SupabaseCustomerRepository(client),
    postalCodeLookup: ViaCepLookup(http.Client()),
  );
  final home = client.auth.currentSession == null
      ? const SignInEntry()
      : const CustomerTabBar();

  runApp(
    RepositoryProvider.value(
      value: dependencies,
      child: ConectaApp(home: home),
    ),
  );
}
