import 'package:conecta/features/hot_petro_mode/domain/counter_redemption.dart';
import 'package:conecta/features/hot_petro_mode/domain/watch_todays_redemptions.dart';
import 'package:conecta/features/hot_petro_mode/presentation/hot_petro_mode_cubit.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/hot_petro_mode_fakes.dart';

void main() {
  test('shows the redemptions of the day and the new ones on the top (HU34 '
      'criteria 1 and 2)', () async {
    final repository = FakeHotPetroModeRepository();
    final cubit = HotPetroModeCubit(
      watchTodaysRedemptions: WatchTodaysRedemptions(repository),
    );

    expect(cubit.state.redemptions, isNull);

    cubit.start();
    await pumpEventQueue();

    expect(cubit.state.redemptions, sampleCounterRedemptions);

    repository.complete(
      CounterRedemption(
        completedAt: DateTime(2026, 12, 1, 15),
        customerName: 'Lucas F.',
        points: Decimal.fromInt(20),
        operatorName: 'Ana L.',
      ),
    );
    await pumpEventQueue();

    expect(cubit.state.redemptions!.first.customerName, 'Lucas F.');
    await cubit.close();
  });
}
