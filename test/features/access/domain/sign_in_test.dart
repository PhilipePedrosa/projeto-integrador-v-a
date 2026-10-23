import 'package:conecta/core/domain/cpf.dart';
import 'package:conecta/core/domain/password.dart';
import 'package:conecta/features/access/domain/sign_in.dart';
import 'package:conecta/features/access/domain/sign_in_errors.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';

void main() {
  test('signs in with the document and the password', () async {
    final repository = FakeAuthRepository();

    final session = await SignIn(repository)
        .execute(Cpf('529.982.247-25'), Password.create('482915'));

    expect(session.userId, 'customer-1');
    expect(repository.attempts, [('52998224725', '482915')]);
  });

  test('passes on the lock with its end (RN17)', () async {
    final lockEnd = DateTime.utc(2026, 10, 21, 22, 15);
    final repository = FakeAuthRepository(failure: SignInLocked(lockEnd));

    await expectLater(
      SignIn(repository).execute(Cpf('52998224725'), Password.create('482915')),
      throwsA(
        isA<SignInLocked>().having((lock) => lock.until, 'until', lockEnd),
      ),
    );
  });
}
