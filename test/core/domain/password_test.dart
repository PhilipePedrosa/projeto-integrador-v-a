import 'package:conecta/core/domain/password.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('creates a password with exactly 6 digits (RN14)', () {
    expect(Password.create('482915').value, '482915');
  });

  test('rejects a password that is not made of exactly 6 digits', () {
    for (final value in ['48291', '4829150', '48a915', '']) {
      expect(
        () => Password.create(value),
        throwsFormatException,
        reason: value,
      );
    }
  });

  test('identifies the default temporary password (RN11)', () {
    expect(Password.create('123123').isTemporary(), isTrue);
    expect(Password.create('482915').isTemporary(), isFalse);
  });
}
