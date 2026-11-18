import 'package:conecta/features/redemption/domain/operator_names.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/redemption_fakes.dart';

void main() {
  test('abbreviates the name to the first name and the initial of the last '
      'one (RN24)', () {
    expect(abbreviatedName('João Pereira'), 'João P.');
    expect(abbreviatedName('  Maria da Silva Souza '), 'Maria S.');
    expect(abbreviatedName('Ana'), 'Ana');
  });

  test('shows the user name of the operators whose abbreviations repeat '
      '(RN24)', () {
    expect(operatorLabels([ana, joao, rafaelDias, rafaelDuarte]), {
      'op-ana': 'Ana L.',
      'op-joao': 'João P.',
      'op-rafael-dias': 'rafael.dias',
      'op-rafael-duarte': 'rafael.duarte',
    });
  });
}
