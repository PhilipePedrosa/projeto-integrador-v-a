import 'package:conecta/features/redemption/domain/prepare_redemption.dart';
import 'package:conecta/features/redemption/domain/redemption_step.dart';
import 'package:conecta/features/redemption/presentation/prepare_redemption_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PrepareRedemptionCubit extends Cubit<PrepareRedemptionState> {
  PrepareRedemptionCubit({required this._prepareRedemption})
    : super(const PrepareRedemptionState());

  final PrepareRedemption _prepareRedemption;

  Future<void> load() => _show(_prepareRedemption.nextStep());

  Future<void> finishTutorial() => _show(_prepareRedemption.finishTutorial());

  Future<void> requestPermission() {
    return _show(_prepareRedemption.requestPermission());
  }

  Future<void> openSettings() => _prepareRedemption.openSettings();

  Future<void> _show(Future<RedemptionStep> step) async {
    emit(PrepareRedemptionState(step: await step));
  }
}
