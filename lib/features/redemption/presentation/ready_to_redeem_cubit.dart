import 'dart:async';

import 'package:conecta/features/redemption/domain/become_visible.dart';
import 'package:conecta/features/redemption/domain/follow_pairing.dart';
import 'package:conecta/features/redemption/domain/pairing_stage.dart';
import 'package:conecta/features/redemption/domain/presence.dart';
import 'package:conecta/features/redemption/domain/presence_pairing.dart';
import 'package:conecta/features/redemption/domain/redemption_cart.dart';
import 'package:conecta/features/redemption/domain/redemption_errors.dart';
import 'package:conecta/features/redemption/presentation/ready_to_redeem_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

export 'package:conecta/features/redemption/presentation/ready_to_redeem_state.dart';

class ReadyToRedeemCubit extends Cubit<ReadyToRedeemState> {
  ReadyToRedeemCubit({
    required this._becomeVisible,
    required this._followPairing,
    required this._order,
    this._heartbeat = const Duration(seconds: 3),
  }) : super(const ReadyToRedeemState());

  final BecomeVisible _becomeVisible;
  final FollowPairing _followPairing;
  final RedemptionCart _order;
  final Duration _heartbeat;
  StreamSubscription<PresencePairing?>? _pairings;
  Timer? _touches;

  Future<void> start() async {
    emit(const ReadyToRedeemState());

    try {
      final presence = await _becomeVisible.start(_order);

      emit(ReadyToRedeemState(presence: presence));
      _follow(presence);
    } on BluetoothUnavailable {
      emit(const ReadyToRedeemState(failure: ReadyFailure.bluetoothOff));
    } on Exception {
      emit(const ReadyToRedeemState(failure: ReadyFailure.offline));
    }
  }

  void _follow(Presence presence) {
    _pairings = _followPairing.watch(presence.token).listen(_see);
    _touches = Timer.periodic(_heartbeat, (_) => _followPairing.touch());
  }

  void _see(PresencePairing? pairing) {
    if (pairing == null || isClosed) {
      return;
    }

    if (!pairing.isPaired) {
      _lose();
    } else if (!pairing.requested && pairing.operatorSilent) {
      _followPairing.release();
    } else {
      _show(pairing);
    }
  }

  void _show(PresencePairing pairing) {
    if (!pairing.acknowledged) {
      _followPairing.acknowledge();
    }

    emit(
      ReadyToRedeemState(
        presence: state.presence,
        stage: pairing.acknowledged
            ? PairingStage.paired
            : PairingStage.pairing,
        operatorName: pairing.operatorName,
      ),
    );
  }

  void _lose() {
    emit(
      ReadyToRedeemState(
        presence: state.presence,
        notice: switch (state.operatorName) {
          final name? => '$name saiu do resgate. Nada foi debitado.',
          null => state.notice,
        },
      ),
    );
  }

  @override
  Future<void> close() async {
    _touches?.cancel();
    unawaited(_pairings?.cancel());
    await _becomeVisible.stop();

    return super.close();
  }
}
