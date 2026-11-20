import 'dart:async';

import 'package:conecta/features/redemption/domain/counter_customer.dart';
import 'package:conecta/features/redemption/domain/customer_discount.dart';
import 'package:conecta/features/redemption/domain/operator_access.dart';
import 'package:conecta/features/redemption/domain/operator_access_errors.dart';
import 'package:conecta/features/redemption/domain/permission_state.dart';
import 'package:conecta/features/redemption/domain/presence.dart';
import 'package:conecta/features/redemption/domain/presence_beacon.dart';
import 'package:conecta/features/redemption/domain/presence_scanner.dart';
import 'package:conecta/features/redemption/domain/presence_sighting.dart';
import 'package:conecta/features/redemption/domain/redemption_cart.dart';
import 'package:conecta/features/redemption/domain/redemption_operator.dart';
import 'package:conecta/features/redemption/domain/redemption_outcome.dart';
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

const mariaToken = 'aaaaaaaaaaaaaaaaaaaaaaaa';
const ricardoToken = 'bbbbbbbbbbbbbbbbbbbbbbbb';
const strangerToken = 'cccccccccccccccccccccccc';

final gasolineDiscount = CustomerDiscount(
  id: 'discount-1',
  amount: Decimal.fromInt(20),
  fuelName: 'Gasolina comum',
  validUntil: DateTime(2026, 11, 15, 23, 59),
);

final maria = CounterCustomer(name: 'Maria S.', discounts: [gasolineDiscount]);
const ricardo = CounterCustomer(name: 'Ricardo A.', discounts: []);

class FakeRedemptionRepository implements RedemptionRepository {
  FakeRedemptionRepository({
    this.failure,
    Map<String, CounterCustomer>? present,
  }) : present = present ?? {mariaToken: maria, ricardoToken: ricardo};

  Exception? failure;
  final Map<String, CounterCustomer> present;
  final identified = <String>[];
  Completer<void>? identifyGate;
  final requests = <(String?, String, RedemptionCart)>[];
  final cancelled = <(String?, String)>[];
  final outcomes = StreamController<RedemptionOutcome>.broadcast();
  Exception? requestFailure;
  var published = 0;
  var withdrawn = 0;

  @override
  Future<CounterCustomer?> identifyPresence(String token) async {
    identified.add(token);
    await identifyGate?.future;

    return present[token];
  }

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

  @override
  Future<String> requestRedemption(
    RedemptionOperator operator,
    String token,
    RedemptionCart cart,
  ) async {
    if (requestFailure case final failure?) {
      throw failure;
    }

    requests.add((operator.accessToken, token, cart));

    return 'redemption-1';
  }

  @override
  Future<void> cancelRedemption(RedemptionOperator operator, String id) async {
    cancelled.add((operator.accessToken, id));
  }

  @override
  Stream<RedemptionOutcome> watchRedemption(String id) => outcomes.stream;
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

const ana = RedemptionOperator(
  id: 'op-ana',
  username: 'ana.lima',
  name: 'Ana Lima',
);
const joao = RedemptionOperator(
  id: 'op-joao',
  username: 'joao.frentista',
  name: 'João Pereira',
);
const rafaelDias = RedemptionOperator(
  id: 'op-rafael-dias',
  username: 'rafael.dias',
  name: 'Rafael Dias',
);
const rafaelDuarte = RedemptionOperator(
  id: 'op-rafael-duarte',
  username: 'rafael.duarte',
  name: 'Rafael Duarte',
);

class FakeOperatorAccess implements OperatorAccess {
  FakeOperatorAccess({
    this.operators = const [ana, joao, rafaelDias, rafaelDuarte],
    this.password = '654321',
    this.failure,
  });

  final List<RedemptionOperator> operators;
  final String password;
  Exception? failure;
  final attempts = <(String, String)>[];

  @override
  Future<List<RedemptionOperator>> activeOperators() async => operators;

  @override
  Future<RedemptionOperator> authenticate(
    RedemptionOperator operator,
    String password,
  ) async {
    attempts.add((operator.username, password));

    if (failure case final failure?) {
      throw failure;
    }

    if (password != this.password) {
      throw const WrongOperatorPassword();
    }

    return operator.withAccessToken('token-of-${operator.username}');
  }
}

class FakePresenceScanner implements PresenceScanner {
  StreamController<PresenceSighting>? _controller;
  var scans = 0;

  bool get isScanning => _controller != null;

  @override
  Stream<PresenceSighting> scan() {
    scans++;
    _controller = StreamController(onCancel: () => _controller = null);

    return _controller!.stream;
  }

  void see(String token, int rssi) {
    _controller!.add(PresenceSighting(token: token, rssi: rssi));
  }

  void fail(Exception error) => _controller!.addError(error);
}
