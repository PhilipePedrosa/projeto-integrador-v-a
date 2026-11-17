import 'package:conecta/features/redemption/domain/permission_state.dart';
import 'package:conecta/features/redemption/domain/redemption_permissions.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionHandlerRedemptionPermissions implements RedemptionPermissions {
  const PermissionHandlerRedemptionPermissions();

  static const _android = [
    Permission.bluetoothScan,
    Permission.bluetoothAdvertise,
    Permission.bluetoothConnect,
  ];
  static const _ios = [Permission.bluetooth];

  List<Permission> get _permissions =>
      defaultTargetPlatform == TargetPlatform.iOS ? _ios : _android;

  @override
  Future<PermissionState> check() async {
    return _stateOf([
      for (final permission in _permissions) await permission.status,
    ]);
  }

  @override
  Future<PermissionState> request() async {
    return _stateOf((await _permissions.request()).values);
  }

  @override
  Future<void> openSettings() => openAppSettings();

  static PermissionState _stateOf(Iterable<PermissionStatus> statuses) {
    if (statuses.every((status) => status.isGranted)) {
      return PermissionState.granted;
    }

    final blocked = statuses.any(
      (status) => status.isPermanentlyDenied || status.isRestricted,
    );

    return blocked
        ? PermissionState.permanentlyDenied
        : PermissionState.requestable;
  }
}
