import 'package:conecta/core/domain/password.dart';
import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/access/domain/change_temporary_password.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';

void main() {
  late FakeAuthRepository repository;

  setUp(() => repository = FakeAuthRepository(role: Role.attendant));

  test(
    'changes the temporary password and returns the new session (RF07)',
    () async {
      final session = await ChangeTemporaryPassword(repository)
          .execute(Password.create('482915'));

      expect(repository.changedPasswords, ['482915']);
      expect(session.role, Role.attendant);
      expect(session.temporaryPassword, isFalse);
    },
  );

  test('refuses 123123 as the new password (RN13)', () async {
    await expectLater(
      ChangeTemporaryPassword(repository).execute(Password.create('123123')),
      throwsA(isA<RepeatedTemporaryPassword>()),
    );
    expect(repository.changedPasswords, isEmpty);
  });
}
