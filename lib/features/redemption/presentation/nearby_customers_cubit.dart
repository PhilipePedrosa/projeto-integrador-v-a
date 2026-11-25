import 'dart:async';

import 'package:conecta/features/redemption/domain/find_nearby_customers.dart';
import 'package:conecta/features/redemption/domain/nearby_customers.dart';
import 'package:conecta/features/redemption/domain/presence_sighting.dart';
import 'package:conecta/features/redemption/domain/redemption_errors.dart';
import 'package:conecta/features/redemption/presentation/nearby_customers_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

export 'package:conecta/features/redemption/presentation/nearby_customers_state.dart';

class NearbyCustomersCubit extends Cubit<NearbyCustomersState> {
  NearbyCustomersCubit({
    required this._findNearbyCustomers,
    this._now = DateTime.now,
  }) : super(const NearbyCustomersState());

  static const _refresh = Duration(seconds: 1);

  final FindNearbyCustomers _findNearbyCustomers;
  final DateTime Function() _now;
  final _nearby = NearbyCustomers();
  StreamSubscription<PresenceSighting>? _sightings;
  Timer? _timer;
  String? _notice;

  void notify(String notice) {
    _notice = notice;
    _show();
  }

  void start() {
    _sightings = _findNearbyCustomers.sightings().listen(
      _see,
      onError: (Object error) {
        if (error is BluetoothUnavailable) {
          emit(NearbyCustomersState(bluetoothOff: true, notice: _notice));
        }
      },
    );
    _timer = Timer.periodic(_refresh, (_) => _show());
  }

  Future<void> _see(PresenceSighting sighting) async {
    _nearby.see(sighting.token, sighting.rssi, _now());

    if (_nearby.needsIdentification(sighting.token)) {
      _nearby.markPending(sighting.token);
      _nearby.identify(
        sighting.token,
        await _findNearbyCustomers.identify(sighting.token),
      );
    }

    _show();
  }

  void _show() {
    if (!isClosed) {
      emit(
        NearbyCustomersState(customers: _nearby.list(_now()), notice: _notice),
      );
    }
  }

  @override
  Future<void> close() async {
    _timer?.cancel();
    await _sightings?.cancel();

    return super.close();
  }
}
