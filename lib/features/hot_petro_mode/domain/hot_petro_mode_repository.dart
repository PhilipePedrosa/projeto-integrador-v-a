import 'package:conecta/features/hot_petro_mode/domain/counter_redemption.dart';

abstract interface class HotPetroModeRepository {
  Future<List<CounterRedemption>> todays();

  Stream<void> changes();
}
