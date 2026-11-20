import 'dart:async';

import 'package:conecta/features/redemption/domain/redemption_operator.dart';
import 'package:conecta/features/redemption/domain/redemption_outcome.dart';
import 'package:conecta/features/redemption/domain/redemption_status.dart';
import 'package:conecta/features/redemption/domain/request_redemption.dart';
import 'package:conecta/features/redemption/presentation/awaiting_confirmation_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

export 'package:conecta/features/redemption/presentation/awaiting_confirmation_state.dart';

class AwaitingConfirmationCubit extends Cubit<AwaitingConfirmationState> {
  AwaitingConfirmationCubit({
    required this._requestRedemption,
    required this._operator,
    required this._redemptionId,
  }) : super(const AwaitingConfirmationState());

  final RequestRedemption _requestRedemption;
  final RedemptionOperator _operator;
  final String _redemptionId;
  StreamSubscription<RedemptionOutcome>? _outcomes;

  void start() {
    _outcomes = _requestRedemption.watch(_redemptionId).listen((outcome) {
      if (outcome.status != RedemptionStatus.pending) {
        emit(AwaitingConfirmationState(outcome: outcome));
      }
    });
  }

  Future<void> cancel() async {
    emit(const AwaitingConfirmationState(isCancelling: true));
    await _requestRedemption.cancel(_operator, _redemptionId);
  }

  @override
  Future<void> close() async {
    await _outcomes?.cancel();

    return super.close();
  }
}
