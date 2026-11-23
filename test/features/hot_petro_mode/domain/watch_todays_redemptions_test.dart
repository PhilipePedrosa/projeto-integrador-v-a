import 'package:conecta/features/hot_petro_mode/domain/counter_redemption.dart';
import 'package:conecta/features/hot_petro_mode/domain/watch_todays_redemptions.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/hot_petro_mode_fakes.dart';

void main() {
  test('shows the redemptions of the day and reads them again on each '
      'change (HU34 criteria 1 and 2)', () async {
    final repository = FakeHotPetroModeRepository();
    final lists = <List<CounterRedemption>>[];
    final subscription = WatchTodaysRedemptions(repository)
        .execute()
        .listen(lists.add);
    await pumpEventQueue();

    repository.complete(
      CounterRedemption(
        completedAt: DateTime(2026, 12, 1, 15),
        customerName: 'Lucas F.',
        points: Decimal.fromInt(20),
        operatorName: 'Ana L.',
      ),
    );
    await pumpEventQueue();
    await subscription.cancel();

    expect(lists, hasLength(2));
    expect(lists.first.map((r) => r.customerName), ['Ricardo A.', 'Maria S.']);
    expect(lists.last.first.customerName, 'Lucas F.');
    expect(repository.reads, 2);
  });
}
