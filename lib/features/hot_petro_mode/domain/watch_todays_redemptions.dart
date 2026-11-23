import 'dart:async';

import 'package:conecta/features/hot_petro_mode/domain/counter_redemption.dart';
import 'package:conecta/features/hot_petro_mode/domain/hot_petro_mode_repository.dart';

class WatchTodaysRedemptions {
  const WatchTodaysRedemptions(this._repository);

  final HotPetroModeRepository _repository;

  Stream<List<CounterRedemption>> execute() {
    late final StreamController<List<CounterRedemption>> controller;
    StreamSubscription<void>? changes;

    Future<void> read() async => controller.add(await _repository.todays());

    controller = StreamController<List<CounterRedemption>>(
      onListen: () {
        unawaited(read());
        changes = _repository.changes().listen((_) => read());
      },
      onCancel: () => changes?.cancel(),
    );

    return controller.stream;
  }
}
