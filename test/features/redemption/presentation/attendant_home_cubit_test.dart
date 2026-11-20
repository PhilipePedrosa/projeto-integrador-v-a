import 'package:conecta/features/redemption/domain/list_my_redemptions.dart';
import 'package:conecta/features/redemption/presentation/attendant_home_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/redemption_fakes.dart';

void main() {
  late FakeRedemptionRepository repository;
  late AttendantHomeCubit cubit;

  setUp(() {
    repository = FakeRedemptionRepository();
    cubit = AttendantHomeCubit(
      listMyRedemptions: ListMyRedemptions(repository),
    );
  });

  test('loads the own redemptions of the day (RN39)', () async {
    await cubit.load();

    expect(cubit.state.redemptions, sampleTodays);
  });

  test('keeps the last list when the server does not answer', () async {
    await cubit.load();
    repository.todaysFailure = Exception('offline');

    await cubit.load();

    expect(cubit.state.redemptions, sampleTodays);
  });
}
