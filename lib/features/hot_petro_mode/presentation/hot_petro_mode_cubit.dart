import 'dart:async';

import 'package:conecta/features/hot_petro_mode/domain/counter_redemption.dart';
import 'package:conecta/features/hot_petro_mode/domain/watch_todays_redemptions.dart';
import 'package:conecta/features/hot_petro_mode/presentation/hot_petro_mode_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

export 'package:conecta/features/hot_petro_mode/presentation/hot_petro_mode_state.dart';

class HotPetroModeCubit extends Cubit<HotPetroModeState> {
  HotPetroModeCubit({required this._watchTodaysRedemptions})
    : super(const HotPetroModeState());

  final WatchTodaysRedemptions _watchTodaysRedemptions;
  StreamSubscription<List<CounterRedemption>>? _redemptions;

  void start() {
    _redemptions = _watchTodaysRedemptions.execute().listen(
      (redemptions) => emit(HotPetroModeState(redemptions: redemptions)),
    );
  }

  @override
  Future<void> close() async {
    await _redemptions?.cancel();

    return super.close();
  }
}
