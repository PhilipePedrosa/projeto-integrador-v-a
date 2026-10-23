import 'package:conecta/core/domain/cpf.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('validation', () {
    test('accepts a CPF with correct check digits', () {
      expect(Cpf('529.982.247-25').isValid(), isTrue);
      expect(Cpf('52998224725').isValid(), isTrue);
    });

    test('accepts a check digit 0 that comes from the remainder 10', () {
      expect(Cpf('100.000.001-08').isValid(), isTrue);
    });

    test('rejects a CPF with a wrong check digit', () {
      expect(Cpf('529.982.247-24').isValid(), isFalse);
    });

    test('rejects a CPF with all digits equal', () {
      expect(Cpf('111.111.111-11').isValid(), isFalse);
    });

    test('rejects a CPF without 11 digits', () {
      expect(Cpf('529.982.247').isValid(), isFalse);
      expect(Cpf('').isValid(), isFalse);
    });
  });

  test('keeps only the digits as the value', () {
    expect(Cpf('529.982.247-25').value, '52998224725');
  });

  test('formats the value with the usual mask', () {
    expect(Cpf('52998224725').formatted(), '529.982.247-25');
  });
}
