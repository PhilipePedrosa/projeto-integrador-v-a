import 'package:conecta/features/redemption/domain/become_visible.dart';
import 'package:conecta/features/redemption/domain/redemption_cart.dart';
import 'package:conecta/features/redemption/domain/redemption_errors.dart';
import 'package:conecta/features/redemption/presentation/ready_to_redeem_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

export 'package:conecta/features/redemption/presentation/ready_to_redeem_state.dart';

class ReadyToRedeemCubit extends Cubit<ReadyToRedeemState> {
  ReadyToRedeemCubit({required this._becomeVisible, required this._order})
    : super(const ReadyToRedeemState());

  final BecomeVisible _becomeVisible;
  final RedemptionCart _order;

  Future<void> start() async {
    emit(const ReadyToRedeemState());

    try {
      emit(ReadyToRedeemState(presence: await _becomeVisible.start(_order)));
    } on BluetoothUnavailable {
      emit(const ReadyToRedeemState(failure: ReadyFailure.bluetoothOff));
    } on Exception {
      emit(const ReadyToRedeemState(failure: ReadyFailure.offline));
    }
  }

  @override
  Future<void> close() async {
    await _becomeVisible.stop();

    return super.close();
  }
}
