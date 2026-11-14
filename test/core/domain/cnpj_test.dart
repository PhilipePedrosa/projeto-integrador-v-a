import 'package:conecta/core/domain/cnpj.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('validation', () {
    test('accepts a numeric CNPJ with correct check digits', () {
      expect(Cnpj('11.222.333/0001-81').isValid(), isTrue);
      expect(Cnpj('11222333000181').isValid(), isTrue);
    });

    test('accepts an alphanumeric CNPJ of the IN RFB 2.229/2024', () {
      expect(Cnpj('12.ABC.345/01DE-35').isValid(), isTrue);
      expect(Cnpj('AB.12C.D34/EF56-02').isValid(), isTrue);
    });

    test('accepts the letters in lowercase', () {
      expect(Cnpj('12.abc.345/01de-35').isValid(), isTrue);
    });

    test('accepts a check digit 0 that comes from a remainder below 2', () {
      expect(Cnpj('10.000.000/0003-07').isValid(), isTrue);
    });

    test('rejects a CNPJ with a wrong check digit', () {
      expect(Cnpj('11.222.333/0001-82').isValid(), isFalse);
      expect(Cnpj('12.ABC.345/01DE-36').isValid(), isFalse);
    });

    test('rejects a CNPJ with letters in the check digits', () {
      expect(Cnpj('12.ABC.345/01DE-3A').isValid(), isFalse);
    });

    test('rejects a CNPJ with all characters equal', () {
      expect(Cnpj('00.000.000/0000-00').isValid(), isFalse);
    });

    test('rejects a CNPJ without 14 characters', () {
      expect(Cnpj('11.222.333/0001').isValid(), isFalse);
      expect(Cnpj('').isValid(), isFalse);
    });
  });

  test('keeps only the digits and the uppercase letters as the value', () {
    expect(Cnpj('12.abc.345/01de-35').value, '12ABC34501DE35');
  });

  test('formats the value with the usual mask', () {
    expect(Cnpj('12ABC34501DE35').formatted(), '12.ABC.345/01DE-35');
  });
}
