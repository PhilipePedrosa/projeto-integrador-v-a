import 'package:conecta/features/redemption/domain/confirm_redemption.dart';
import 'package:conecta/features/redemption/domain/confirmation_result.dart';
import 'package:conecta/features/redemption/domain/redemption_outcome.dart';
import 'package:conecta/features/redemption/domain/redemption_status.dart';
import 'package:conecta/features/redemption/presentation/redemption_confirmation_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';
import '../../../support/redemption_fakes.dart';

void main() {
  late FakeRedemptionRepository repository;

  Future<RedemptionConfirmationCubit> requested({
    bool recognizes = true,
  }) async {
    repository = FakeRedemptionRepository();
    final cubit = RedemptionConfirmationCubit(
      confirmRedemption: ConfirmRedemption(
        repository,
        FakeBiometricAuthenticator(recognizes: recognizes),
      ),
    )..start();

    repository.incoming.add('redemption-1');
    await pumpEventQueue();

    return cubit;
  }

  test('shows the request that reached the customer (sd22)', () async {
    final cubit = await requested();

    expect(cubit.state.request, sampleIncoming);
    expect(cubit.state.result, isNull);
  });

  test('confirms with the biometrics and shows the receipt (HU32 criterion '
      '1)', () async {
    final cubit = await requested();

    await cubit.confirm();

    expect(repository.confirmed, ['redemption-1']);
    expect(cubit.state.result, Completed(sampleReceipt));
  });

  test('shows the reason when the server does not complete it (HU32 '
      'criterion 2)', () async {
    final cubit = await requested();
    repository.confirmation = const NotCompleted('insufficient_points');

    await cubit.confirm();

    expect(cubit.state.result, const NotCompleted('insufficient_points'));
  });

  test('keeps the request when the biometrics fails', () async {
    final cubit = await requested(recognizes: false);

    await cubit.confirm();

    expect(cubit.state.result, isNull);
    expect(cubit.state.errorMessage, RedemptionConfirmationCubit.notRecognized);
    expect(repository.confirmed, isEmpty);
  });

  test('refuses the redemption (HU32 criterion 3)', () async {
    final cubit = await requested();

    await cubit.refuse();

    expect(repository.refused, ['redemption-1']);
    expect(cubit.state.result, const NotCompleted('refused'));
  });

  test(
    'shows that the operator cancelled the redemption (HU31 criterion 3)',
    () async {
      final cubit = await requested();

      repository.outcomes.add(
        const RedemptionOutcome(
          status: RedemptionStatus.cancelled,
          reason: 'cancelled',
        ),
      );
      await pumpEventQueue();

      expect(cubit.state.result, const NotCompleted('cancelled'));
    },
  );

  test('stays busy while the server confirms', () async {
    final cubit = await requested();
    final busy = <bool>[];
    final subscription = cubit.stream.listen((state) => busy.add(state.isBusy));

    await cubit.confirm();
    await pumpEventQueue();
    await subscription.cancel();

    expect(busy, [true, false]);
  });
  test('keeps the request while the redemption is still pending', () async {
    final cubit = await requested();

    repository.outcomes.add(
      const RedemptionOutcome(status: RedemptionStatus.pending),
    );
    await pumpEventQueue();

    expect(cubit.state.request, sampleIncoming);
    expect(cubit.state.result, isNull);
  });

  test('stays busy while the server refuses', () async {
    final cubit = await requested();
    final busy = <bool>[];
    final subscription = cubit.stream.listen((state) => busy.add(state.isBusy));

    await cubit.refuse();
    await pumpEventQueue();
    await subscription.cancel();

    expect(busy, [true, false]);
  });
  test('keeps the request when the server does not answer', () async {
    final cubit = await requested();
    repository.confirmFailure = Exception('offline');

    await cubit.confirm();

    expect(cubit.state.request, sampleIncoming);
    expect(cubit.state.result, isNull);
    expect(cubit.state.errorMessage, RedemptionConfirmationCubit.failed);
  });
}
