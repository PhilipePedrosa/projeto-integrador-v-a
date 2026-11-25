import 'dart:async';

import 'package:conecta/features/redemption/domain/nearby_customer.dart';
import 'package:conecta/features/redemption/domain/pair_with_customer.dart';
import 'package:conecta/features/redemption/domain/pairing_stage.dart';
import 'package:conecta/features/redemption/domain/presence_pairing.dart';
import 'package:conecta/features/redemption/domain/redemption_errors.dart';
import 'package:conecta/features/redemption/domain/redemption_operator.dart';
import 'package:conecta/features/redemption/domain/request_redemption.dart';
import 'package:conecta/features/redemption/presentation/customer_order_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

export 'package:conecta/features/redemption/presentation/customer_order_state.dart';

class CustomerOrderCubit extends Cubit<CustomerOrderState> {
  CustomerOrderCubit({
    required this._requestRedemption,
    required this._pairWithCustomer,
    required this._operator,
    required this._customer,
    this._heartbeat = const Duration(seconds: 3),
  }) : super(const CustomerOrderState());

  static const customerGone =
      'O cliente saiu da tela de resgate. Peça para ele tocar em Resgatar '
      'pontos de novo.';
  static const sendFailed = 'Não foi possível enviar. Tente de novo.';
  static const notPaired =
      'O aparelho do cliente ainda não confirmou. Aguarde a conexão.';

  final RequestRedemption _requestRedemption;
  final PairWithCustomer _pairWithCustomer;
  final RedemptionOperator _operator;
  final NearbyCustomer _customer;
  final Duration _heartbeat;
  StreamSubscription<PresencePairing?>? _pairings;
  Timer? _touches;
  var _holdsPairing = false;

  String get _left => '${_customer.name} saiu do resgate. Nada foi debitado.';

  static String _sentence(String text) => text.endsWith('.') ? text : '$text.';

  Future<void> start() async {
    try {
      await _pairWithCustomer.pair(_operator, _customer.token);
    } on CustomerBusy {
      _exit(_sentence('Outro operador já está atendendo ${_customer.name}'));

      return;
    } on Exception {
      _exit(_left);

      return;
    }

    _holdsPairing = true;
    _pairings = _pairWithCustomer.watch(_customer.token).listen(_see);
    _touches = Timer.periodic(
      _heartbeat,
      (_) => _pairWithCustomer.touch(_operator, _customer.token),
    );
  }

  void _see(PresencePairing? pairing) {
    if (isClosed || state.exited || state.sentId != null) {
      return;
    }

    if (pairing == null ||
        pairing.operatorId != _operator.id ||
        pairing.customerSilent) {
      _undo();
      _exit(_left);

      return;
    }

    if (pairing.acknowledged) {
      emit(state.copyWith(stage: PairingStage.paired));
    }
  }

  Future<void> send() async {
    emit(state.copyWith(isBusy: true));

    try {
      final id = await _requestRedemption.send(_operator, _customer.token);

      _stopFollowing();
      emit(state.copyWith(isBusy: false, sentId: id));
    } on CustomerGone {
      emit(state.copyWith(isBusy: false, errorMessage: customerGone));
    } on NotPaired {
      emit(state.copyWith(isBusy: false, errorMessage: notPaired));
    } on Exception {
      emit(state.copyWith(isBusy: false, errorMessage: sendFailed));
    }
  }

  void cancel() {
    _undo();
    _exit(null);
  }

  void _exit(String? notice) {
    _stopFollowing();

    if (!isClosed) {
      emit(CustomerOrderState(exited: true, exitNotice: notice));
    }
  }

  void _undo() {
    if (_holdsPairing) {
      _holdsPairing = false;
      unawaited(_pairWithCustomer.unpair(_operator, _customer.token));
    }
  }

  void _stopFollowing() {
    _touches?.cancel();
    unawaited(_pairings?.cancel());
  }

  @override
  Future<void> close() {
    _stopFollowing();

    if (state.sentId == null) {
      _undo();
    }

    return super.close();
  }
}
