import 'dart:async';

import 'package:conecta/features/redemption/domain/confirmation_result.dart';
import 'package:conecta/features/redemption/domain/counter_customer.dart';
import 'package:conecta/features/redemption/domain/customer_discount.dart';
import 'package:conecta/features/redemption/domain/incoming_redemption.dart';
import 'package:conecta/features/redemption/domain/operator_access.dart';
import 'package:conecta/features/redemption/domain/operator_access_errors.dart';
import 'package:conecta/features/redemption/domain/operator_redemption.dart';
import 'package:conecta/features/redemption/domain/permission_state.dart';
import 'package:conecta/features/redemption/domain/presence.dart';
import 'package:conecta/features/redemption/domain/presence_beacon.dart';
import 'package:conecta/features/redemption/domain/presence_pairing.dart';
import 'package:conecta/features/redemption/domain/presence_scanner.dart';
import 'package:conecta/features/redemption/domain/presence_sighting.dart';
import 'package:conecta/features/redemption/domain/receipt.dart';
import 'package:conecta/features/redemption/domain/receipt_item.dart';
import 'package:conecta/features/redemption/domain/redemption_cart.dart';
import 'package:conecta/features/redemption/domain/redemption_operator.dart';
import 'package:conecta/features/redemption/domain/redemption_outcome.dart';
import 'package:conecta/features/redemption/domain/redemption_permissions.dart';
import 'package:conecta/features/redemption/domain/redemption_repository.dart';
import 'package:decimal/decimal.dart';

import 'catalog_fakes.dart';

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

final sampleItems = [
  ReceiptItem(
    description: 'Lavagem simples',
    quantity: 1,
    points: Decimal.fromInt(80),
  ),
  ReceiptItem(
    description: 'Desconto de R\$ 20,00, gasolina comum',
    quantity: 1,
    points: Decimal.zero,
  ),
];

final sampleIncoming = IncomingRedemption(
  id: 'redemption-1',
  operatorName: 'João P.',
  items: sampleItems,
  total: Decimal.fromInt(80),
  balance: Decimal.parse('248.5'),
);

final sampleReceipt = Receipt(
  number: 412,
  completedAt: DateTime(2026, 10, 17, 14, 32),
  customerName: 'Maria S.',
  operatorName: 'João P.',
  items: sampleItems,
  total: Decimal.fromInt(80),
);

final sampleTodays = [
  OperatorRedemption(
    customerName: 'Maria S.',
    total: Decimal.fromInt(80),
    items: 'Lavagem simples, Desconto de R\$ 20,00, gasolina comum',
    completedAt: DateTime(2026, 11, 27, 14, 32),
  ),
  OperatorRedemption(
    customerName: 'Lucas F.',
    total: Decimal.fromInt(30),
    items: 'Aromatizante',
    completedAt: DateTime(2026, 11, 27, 8, 47),
  ),
];

final maria = CounterCustomer(
  name: 'Maria S.',
  items: sampleItems,
  total: Decimal.fromInt(80),
);
final ricardo = CounterCustomer(
  name: 'Ricardo A.',
  items: [
    ReceiptItem(
      description: 'Café expresso',
      quantity: 1,
      points: Decimal.fromInt(20),
    ),
  ],
  total: Decimal.fromInt(20),
);

final sampleOrder = const RedemptionCart()
    .withQuantity(product('Lavagem simples', '80'), 1)
    .toggle(gasolineDiscount);

class FakeRedemptionRepository implements RedemptionRepository {
  FakeRedemptionRepository({
    this.failure,
    Map<String, CounterCustomer>? present,
  }) : present = present ?? {mariaToken: maria, ricardoToken: ricardo};

  Exception? failure;
  final Map<String, CounterCustomer> present;
  final identified = <String>[];
  Completer<void>? identifyGate;
  final requests = <(String?, String)>[];
  final publishedOrders = <RedemptionCart>[];
  final cancelled = <(String?, String)>[];
  final outcomes = StreamController<RedemptionOutcome>.broadcast();
  Exception? requestFailure;
  final incoming = StreamController<String>.broadcast();
  ConfirmationResult confirmation = Completed(sampleReceipt);
  final confirmed = <String>[];
  final refused = <String>[];
  List<OperatorRedemption> todays = sampleTodays;
  Exception? todaysFailure;
  Exception? confirmFailure;
  var published = 0;
  var withdrawn = 0;

  @override
  Future<CounterCustomer?> identifyPresence(String token) async {
    identified.add(token);
    await identifyGate?.future;

    return present[token];
  }

  @override
  Future<Presence> publishPresence(RedemptionCart order) async {
    if (failure case final failure?) {
      throw failure;
    }

    published++;
    publishedOrders.add(order);

    return samplePresence;
  }

  @override
  Future<void> withdrawPresence() async => withdrawn++;

  final paired = <(String?, String)>[];
  final unpaired = <(String?, String)>[];
  final touchedPairings = <String>[];
  var acknowledgedPairings = 0;
  var releasedPairings = 0;
  var touchedPresences = 0;
  Exception? pairFailure;
  final pairings = StreamController<PresencePairing?>.broadcast();

  @override
  Future<void> pairPresence(RedemptionOperator operator, String token) async {
    if (pairFailure case final failure?) {
      throw failure;
    }

    paired.add((operator.accessToken, token));
  }

  @override
  Future<void> unpairPresence(RedemptionOperator operator, String token) async {
    unpaired.add((operator.accessToken, token));
  }

  @override
  Future<void> touchPairing(RedemptionOperator operator, String token) async {
    touchedPairings.add(token);
  }

  @override
  Future<void> acknowledgePairing() async => acknowledgedPairings++;

  @override
  Future<void> releasePairing() async => releasedPairings++;

  @override
  Future<void> touchPresence() async => touchedPresences++;

  @override
  Stream<PresencePairing?> watchPresence(String token) => pairings.stream;

  @override
  Future<String> requestRedemption(
    RedemptionOperator operator,
    String token,
  ) async {
    if (requestFailure case final failure?) {
      throw failure;
    }

    requests.add((operator.accessToken, token));

    return 'redemption-1';
  }

  @override
  Future<void> cancelRedemption(RedemptionOperator operator, String id) async {
    cancelled.add((operator.accessToken, id));
  }

  @override
  Stream<RedemptionOutcome> watchRedemption(String id) => outcomes.stream;

  @override
  Stream<String> watchIncoming() => incoming.stream;

  @override
  Future<IncomingRedemption> incomingRedemption(String id) async {
    return sampleIncoming;
  }

  @override
  Future<ConfirmationResult> confirmRedemption(String id) async {
    if (confirmFailure case final failure?) {
      throw failure;
    }

    confirmed.add(id);

    return confirmation;
  }

  @override
  Future<void> refuseRedemption(String id) async => refused.add(id);

  @override
  Future<Receipt> receipt(String id) async => sampleReceipt;

  @override
  Future<List<OperatorRedemption>> myRedemptionsToday() async {
    if (todaysFailure case final failure?) {
      throw failure;
    }

    return todays;
  }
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
  final released = <String>[];

  @override
  Future<List<RedemptionOperator>> activeOperators() async => operators;

  @override
  Future<void> release(RedemptionOperator operator) async {
    released.add(operator.accessToken!);
  }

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

PresencePairing pairingWith({
  String? operatorId = 'op-joao',
  String? operatorName = 'João P.',
  bool acknowledged = false,
  bool requested = false,
  Duration customerAhead = Duration.zero,
}) {
  final noon = DateTime.utc(2026, 11, 25, 12);

  return PresencePairing(
    operatorId: operatorId,
    operatorName: operatorId == null ? null : operatorName,
    acknowledged: acknowledged,
    requested: requested,
    customerSeenAt: noon.add(customerAhead),
    operatorSeenAt: operatorId == null ? null : noon,
  );
}
