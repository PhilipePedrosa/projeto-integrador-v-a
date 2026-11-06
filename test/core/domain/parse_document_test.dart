import 'package:conecta/core/domain/cnpj.dart';
import 'package:conecta/core/domain/cpf.dart';
import 'package:conecta/core/domain/parse_document.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parseDocument', () {
    test('reads 11 characters as a CPF', () {
      final document = parseDocument('529.982.247-25');

      expect(document, isA<Cpf>());
      expect(document.value, '52998224725');
    });

    test('reads 14 characters as a CNPJ', () {
      final document = parseDocument('12.ABC.345/01DE-35');

      expect(document, isA<Cnpj>());
      expect(document.value, '12ABC34501DE35');
    });

    test('reads any other length as an invalid CPF', () {
      final document = parseDocument('529.982');

      expect(document, isA<Cpf>());
      expect(document.isValid(), isFalse);
    });
  });
}
