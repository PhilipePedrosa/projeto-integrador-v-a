import 'package:conecta/features/redemption/data/permission_handler_redemption_permissions.dart';
import 'package:conecta/features/redemption/domain/permission_state.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler_platform_interface/permission_handler_platform_interface.dart';

class FakePermissionPlatform extends PermissionHandlerPlatform {
  final statuses = <Permission, PermissionStatus>{};
  final answers = <Permission, PermissionStatus>{};
  final requested = <List<Permission>>[];
  var settingsOpened = 0;

  @override
  Future<PermissionStatus> checkPermissionStatus(Permission permission) async {
    return statuses[permission] ?? PermissionStatus.denied;
  }

  @override
  Future<Map<Permission, PermissionStatus>> requestPermissions(
    List<Permission> permissions,
  ) async {
    requested.add(permissions);

    return {
      for (final permission in permissions)
        permission: statuses[permission] =
            answers[permission] ?? PermissionStatus.granted,
    };
  }

  @override
  Future<bool> openAppSettings() async {
    settingsOpened++;

    return true;
  }
}

void main() {
  const android = [
    Permission.bluetoothScan,
    Permission.bluetoothAdvertise,
    Permission.bluetoothConnect,
  ];

  late FakePermissionPlatform platform;
  const permissions = PermissionHandlerRedemptionPermissions();

  setUp(() {
    platform = FakePermissionPlatform();
    PermissionHandlerPlatform.instance = platform;
  });

  tearDown(() => debugDefaultTargetPlatformOverride = null);

  group('on Android', () {
    setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.android);

    test('the nearby devices not asked yet can be requested (RF34)', () async {
      expect(await permissions.check(), PermissionState.requestable);
    });

    test(
      'is granted only with the three permissions of nearby devices',
      () async {
        platform.statuses
          ..[Permission.bluetoothScan] = PermissionStatus.granted
          ..[Permission.bluetoothAdvertise] = PermissionStatus.granted;

        expect(await permissions.check(), PermissionState.requestable);

        platform.statuses[Permission.bluetoothConnect] =
            PermissionStatus.granted;

        expect(await permissions.check(), PermissionState.granted);
      },
    );

    test('requests the three permissions together', () async {
      expect(await permissions.request(), PermissionState.granted);
      expect(platform.requested, [android]);
    });

    test('reports one permission denied for good (HU28 criterion 3)', () async {
      platform.answers[Permission.bluetoothAdvertise] =
          PermissionStatus.permanentlyDenied;

      expect(await permissions.request(), PermissionState.permanentlyDenied);
      expect(await permissions.check(), PermissionState.permanentlyDenied);
    });
  });

  group('on iOS', () {
    setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.iOS);

    test('requests the Bluetooth permission', () async {
      expect(await permissions.request(), PermissionState.granted);
      expect(platform.requested, [
        [Permission.bluetooth],
      ]);
    });

    test('treats a restricted Bluetooth as denied for good', () async {
      platform.statuses[Permission.bluetooth] = PermissionStatus.restricted;

      expect(await permissions.check(), PermissionState.permanentlyDenied);
    });
  });

  test('opens the settings of the app (RF35)', () async {
    await permissions.openSettings();

    expect(platform.settingsOpened, 1);
  });
}
