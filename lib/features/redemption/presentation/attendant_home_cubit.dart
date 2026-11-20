import 'package:conecta/features/redemption/domain/list_my_redemptions.dart';
import 'package:conecta/features/redemption/presentation/attendant_home_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

export 'package:conecta/features/redemption/presentation/attendant_home_state.dart';

class AttendantHomeCubit extends Cubit<AttendantHomeState> {
  AttendantHomeCubit({required this._listMyRedemptions})
    : super(const AttendantHomeState());

  final ListMyRedemptions _listMyRedemptions;

  Future<void> load() async {
    try {
      emit(AttendantHomeState(redemptions: await _listMyRedemptions.today()));
    } on Exception {
      return;
    }
  }
}
