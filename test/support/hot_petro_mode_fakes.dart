import 'dart:async';

import 'package:conecta/features/hot_petro_mode/domain/counter_redemption.dart';
import 'package:conecta/features/hot_petro_mode/domain/hot_petro_mode_repository.dart';
import 'package:decimal/decimal.dart';

final sampleCounterRedemptions = [
  CounterRedemption(
    completedAt: DateTime(2026, 12, 1, 14, 32),
    customerName: 'Ricardo A.',
    points: Decimal.fromInt(30),
    operatorName: 'Ana L.',
  ),
  CounterRedemption(
    completedAt: DateTime(2026, 12, 1, 9, 10),
    customerName: 'Maria S.',
    points: Decimal.fromInt(80),
    operatorName: 'João P.',
  ),
];

class FakeHotPetroModeRepository implements HotPetroModeRepository {
  FakeHotPetroModeRepository({List<CounterRedemption>? redemptions})
    : redemptions = redemptions ?? [...sampleCounterRedemptions];

  List<CounterRedemption> redemptions;
  final changed = StreamController<void>.broadcast();
  var reads = 0;

  @override
  Future<List<CounterRedemption>> todays() async {
    reads++;

    return redemptions;
  }

  @override
  Stream<void> changes() => changed.stream;

  void complete(CounterRedemption redemption) {
    redemptions = [redemption, ...redemptions];
    changed.add(null);
  }
}
