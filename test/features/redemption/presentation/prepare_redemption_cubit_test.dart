import 'package:conecta/features/redemption/domain/permission_state.dart';
import 'package:conecta/features/redemption/domain/prepare_redemption.dart';
import 'package:conecta/features/redemption/domain/redemption_step.dart';
import 'package:conecta/features/redemption/presentation/prepare_redemption_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';
import '../../../support/redemption_fakes.dart';

void main() {
  late FakeRedemptionPermissions permissions;

  PrepareRedemptionCubit cubit({
    bool tutorialSeen = false,
    PermissionState state = PermissionState.requestable,
  }) {
    permissions = FakeRedemptionPermissions(state: state);

    return PrepareRedemptionCubit(
      prepareRedemption: PrepareRedemption(
        FakePreferencesRepository(tutorialSeen: tutorialSeen),
        permissions,
      ),
    );
  }

  test('starts without a step while it checks', () {
    expect(cubit().state.step, isNull);
  });

  test(
    'goes through the tutorial, the permission and the redemption',
    () async {
      final preparation = cubit();

      await preparation.load();
      expect(preparation.state.step, RedemptionStep.tutorial);

      await preparation.finishTutorial();
      expect(preparation.state.step, RedemptionStep.permissionRequest);

      await preparation.requestPermission();
      expect(preparation.state.step, RedemptionStep.ready);
    },
  );

  test('checks again after the settings were opened', () async {
    final preparation = cubit(
      tutorialSeen: true,
      state: PermissionState.permanentlyDenied,
    );

    await preparation.load();
    await preparation.openSettings();
    permissions.state = PermissionState.granted;
    await preparation.load();

    expect(permissions.settingsOpened, 1);
    expect(preparation.state.step, RedemptionStep.ready);
  });
}
