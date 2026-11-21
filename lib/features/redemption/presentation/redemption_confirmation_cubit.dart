import 'dart:async';

import 'package:conecta/features/redemption/domain/confirm_redemption.dart';
import 'package:conecta/features/redemption/domain/confirmation_result.dart';
import 'package:conecta/features/redemption/domain/redemption_errors.dart';
import 'package:conecta/features/redemption/domain/redemption_outcome.dart';
import 'package:conecta/features/redemption/domain/redemption_status.dart';
import 'package:conecta/features/redemption/presentation/redemption_confirmation_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

export 'package:conecta/features/redemption/presentation/redemption_confirmation_state.dart';

class RedemptionConfirmationCubit extends Cubit<RedemptionConfirmationState> {
  RedemptionConfirmationCubit({required this._confirmRedemption})
    : super(const RedemptionConfirmationState());

  static const notRecognized =
      'A biometria não foi reconhecida. Tente de novo.';
  static const failed = 'Não foi possível falar com o servidor. Tente de novo.';

  final ConfirmRedemption _confirmRedemption;
  StreamSubscription<String>? _incoming;
  StreamSubscription<RedemptionOutcome>? _outcome;

  void start() {
    _incoming = _confirmRedemption.incoming().listen(_receive);
  }

  Future<void> _receive(String id) async {
    final request = await _confirmRedemption.details(id);

    await _outcome?.cancel();
    _outcome = _confirmRedemption.watch(id).listen((outcome) {
      if (outcome.status == RedemptionStatus.cancelled &&
          state.result == null) {
        emit(
          RedemptionConfirmationState(
            request: state.request,
            result: const NotCompleted('cancelled'),
          ),
        );
      }
    });
    emit(RedemptionConfirmationState(request: request));
  }

  Future<void> confirm() async {
    final request = state.request!;

    emit(RedemptionConfirmationState(request: request, isBusy: true));

    try {
      emit(
        RedemptionConfirmationState(
          request: request,
          result: await _confirmRedemption.confirm(request.id),
        ),
      );
    } on BiometricsNotRecognized {
      emit(
        RedemptionConfirmationState(
          request: request,
          errorMessage: notRecognized,
        ),
      );
    } on Exception {
      emit(RedemptionConfirmationState(request: request, errorMessage: failed));
    }
  }

  Future<void> refuse() async {
    final request = state.request!;

    emit(RedemptionConfirmationState(request: request, isBusy: true));
    await _confirmRedemption.refuse(request.id);
    emit(
      RedemptionConfirmationState(
        request: request,
        result: const NotCompleted('refused'),
      ),
    );
  }

  @override
  Future<void> close() async {
    await _incoming?.cancel();
    await _outcome?.cancel();

    return super.close();
  }
}
