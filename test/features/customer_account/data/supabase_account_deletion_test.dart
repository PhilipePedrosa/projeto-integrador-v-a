import 'package:conecta/features/customer_account/data/supabase_customer_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MockSupabaseClient extends Mock implements SupabaseClient {}

class MockFunctionsClient extends Mock implements FunctionsClient {}

class MockGoTrueClient extends Mock implements GoTrueClient {}

void main() {
  late MockSupabaseClient client;
  late MockFunctionsClient functions;
  late MockGoTrueClient auth;

  setUp(() {
    client = MockSupabaseClient();
    functions = MockFunctionsClient();
    auth = MockGoTrueClient();
    when(() => client.functions).thenReturn(functions);
    when(() => client.auth).thenReturn(auth);
    when(() => auth.signOut(scope: SignOutScope.local))
        .thenAnswer((_) async {});
  });

  test('asks the delete-account function and ends the local session (HU12 '
      'criterion 2)', () async {
    when(() => functions.invoke('delete-account'))
        .thenAnswer((_) async => const FunctionResponse(status: 204));

    await SupabaseCustomerRepository(client).deleteAccount();

    verifyInOrder([
      () => functions.invoke('delete-account'),
      () => auth.signOut(scope: SignOutScope.local),
    ]);
  });

  test('keeps the session when the server refuses', () async {
    when(() => functions.invoke('delete-account'))
        .thenThrow(const FunctionException(status: 500));

    await expectLater(
      SupabaseCustomerRepository(client).deleteAccount(),
      throwsA(isA<FunctionException>()),
    );
    verifyNever(() => auth.signOut(scope: SignOutScope.local));
  });
}
