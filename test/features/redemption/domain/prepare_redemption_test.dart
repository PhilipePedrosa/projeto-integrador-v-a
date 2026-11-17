import 'package:conecta/features/redemption/domain/permission_state.dart';
import 'package:conecta/features/redemption/domain/prepare_redemption.dart';
import 'package:conecta/features/redemption/domain/redemption_step.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';
import '../../../support/redemption_fakes.dart';

void main() {
  late FakePreferencesRepository preferences;
  late FakeRedemptionPermissions permissions;

  PrepareRedemption prepare({
    bool tutorialSeen = true,
    PermissionState state = PermissionState.granted,
    PermissionState answer = PermissionState.granted,
  }) {
    preferences = FakePreferencesRepository(tutorialSeen: tutorialSeen);
    permissions = FakeRedemptionPermissions(state: state, answer: answer);

    return PrepareRedemption(preferences, permissions);
  }

  test('shows the tutorial before everything in the first redemption '
      '(HU28 criterion 1)', () async {
    final step = await prepare(
      tutorialSeen: false,
      state: PermissionState.requestable,
    ).nextStep();

    expect(step, RedemptionStep.tutorial);
  });

  test('remembers the tutorial and goes on to the permission', () async {
    final preparation = prepare(
      tutorialSeen: false,
      state: PermissionState.requestable,
    );

    final step = await preparation.finishTutorial();

    expect(preferences.tutorialSeen, isTrue);
    expect(step, RedemptionStep.permissionRequest);
  });

  test('explains the permission not asked yet before the request of the '
      'system (HU28 criterion 2)', () async {
    final step = await prepare(state: PermissionState.requestable).nextStep();

    expect(step, RedemptionStep.permissionRequest);
    expect(permissions.requests, 0);
  });

  test('is ready once the permission is granted', () async {
    final preparation = prepare(state: PermissionState.requestable);

    expect(await preparation.requestPermission(), RedemptionStep.ready);
    expect(permissions.requests, 1);
  });

  test('keeps the explanation when the user denies the request', () async {
    final step = await prepare(
      state: PermissionState.requestable,
      answer: PermissionState.requestable,
    ).requestPermission();

    expect(step, RedemptionStep.permissionRequest);
  });

  test('shows the denied permission once the system does not ask again '
      '(HU28 criterion 3)', () async {
    expect(
      await prepare(state: PermissionState.permanentlyDenied).nextStep(),
      RedemptionStep.permissionDenied,
    );
    expect(
      await prepare(
        state: PermissionState.requestable,
        answer: PermissionState.permanentlyDenied,
      ).requestPermission(),
      RedemptionStep.permissionDenied,
    );
  });

  test(
    'is ready at once with the tutorial seen and the permission granted',
    () async {
      expect(await prepare().nextStep(), RedemptionStep.ready);
    },
  );

  test('opens the settings of the app (RF35)', () async {
    final preparation = prepare(state: PermissionState.permanentlyDenied);

    await preparation.openSettings();

    expect(permissions.settingsOpened, 1);
  });
}
