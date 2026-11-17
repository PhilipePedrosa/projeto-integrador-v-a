import 'package:conecta/features/redemption/domain/permission_state.dart';
import 'package:conecta/features/redemption/domain/presence.dart';
import 'package:conecta/features/redemption/domain/presence_beacon.dart';
import 'package:conecta/features/redemption/domain/redemption_permissions.dart';
import 'package:conecta/features/redemption/domain/redemption_repository.dart';
import 'package:decimal/decimal.dart';

final samplePresence = Presence(
  token: '0123456789abcdef01234567',
  customerName: 'Maria S.',
  points: Decimal.parse('248.5'),
);

class FakeRedemptionPermissions implements RedemptionPermissions {
  FakeRedemptionPermissions({
    this.state = PermissionState.granted,
    this.answer = PermissionState.granted,
  });

  PermissionState state;
  PermissionState answer;
  var requests = 0;
  var settingsOpened = 0;

  @override
  Future<PermissionState> check() async => state;

  @override
  Future<PermissionState> request() async {
    requests++;

    return state = answer;
  }

  @override
  Future<void> openSettings() async => settingsOpened++;
}

class FakeRedemptionRepository implements RedemptionRepository {
  FakeRedemptionRepository({this.failure});

  Exception? failure;
  var published = 0;
  var withdrawn = 0;

  @override
  Future<Presence> publishPresence() async {
    if (failure case final failure?) {
      throw failure;
    }

    published++;

    return samplePresence;
  }

  @override
  Future<void> withdrawPresence() async => withdrawn++;
}

class FakePresenceBeacon implements PresenceBeacon {
  FakePresenceBeacon({this.failure});

  Exception? failure;
  final started = <String>[];
  var stopped = 0;

  @override
  Future<void> start(String token) async {
    if (failure case final failure?) {
      throw failure;
    }

    started.add(token);
  }

  @override
  Future<void> stop() async => stopped++;
}
