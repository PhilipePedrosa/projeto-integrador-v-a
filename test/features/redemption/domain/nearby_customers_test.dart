import 'package:conecta/features/redemption/domain/nearby_customers.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/redemption_fakes.dart';

void main() {
  final start = DateTime(2026, 11, 25, 14);

  DateTime at(int seconds) => start.add(Duration(seconds: seconds));

  test('lists a customer in the screen of the redemption with the name '
      '(HU30 criterion 1)', () {
    final nearby = NearbyCustomers()
      ..see(mariaToken, -60, at(0))
      ..identify(mariaToken, maria);

    final customers = nearby.list(at(1));

    expect(customers.single.token, mariaToken);
    expect(customers.single.name, 'Maria S.');
    expect(customers.single.items, sampleItems);
    expect(customers.single.total, Decimal.fromInt(80));
  });

  test('puts the strongest signal first, by the average of the last '
      'readings (HU30 criterion 2, RN42)', () {
    final nearby = NearbyCustomers(window: 3)
      ..identify(mariaToken, maria)
      ..identify(ricardoToken, ricardo)
      ..see(mariaToken, -10, at(0))
      ..see(ricardoToken, -70, at(0));

    for (final second in [1, 2, 3]) {
      nearby
        ..see(mariaToken, -80, at(second))
        ..see(ricardoToken, -70, at(second));
    }

    expect(nearby.list(at(3)).map((customer) => customer.name), [
      'Ricardo A.',
      'Maria S.',
    ]);
  });

  test('takes the customer out once the signal is gone for 5 seconds '
      '(HU30 criterion 4)', () {
    final nearby = NearbyCustomers()
      ..see(mariaToken, -60, at(0))
      ..identify(mariaToken, maria);

    expect(nearby.list(at(5)), hasLength(1));
    expect(nearby.list(at(6)), isEmpty);

    nearby.see(mariaToken, -60, at(7));

    expect(nearby.list(at(7)), hasLength(1));
  });

  test('asks once for the identification of each identifier', () {
    final nearby = NearbyCustomers()..see(mariaToken, -60, at(0));

    expect(nearby.needsIdentification(mariaToken), isTrue);

    nearby.markPending(mariaToken);

    expect(nearby.needsIdentification(mariaToken), isFalse);
    expect(nearby.list(at(0)), isEmpty);
  });

  test('ignores the identifiers that identify nobody', () {
    final nearby = NearbyCustomers()
      ..see(strangerToken, -40, at(0))
      ..identify(strangerToken, null);

    expect(nearby.needsIdentification(strangerToken), isFalse);
    expect(nearby.list(at(0)), isEmpty);
  });
}
