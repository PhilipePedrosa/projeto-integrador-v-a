import 'dart:async';

import 'package:conecta/core/domain/fuel.dart';
import 'package:conecta/features/catalog/domain/get_fuels.dart';
import 'package:conecta/features/catalog/presentation/totem_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class TotemCubit extends Cubit<TotemState> {
  TotemCubit({required this._getFuels}) : super(const TotemState());

  final GetFuels _getFuels;
  StreamSubscription<List<Fuel>>? _subscription;

  void load() {
    _subscription = _getFuels.execute().listen(
      (fuels) => emit(TotemState(fuels: fuels)),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();

    return super.close();
  }
}
