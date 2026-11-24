import 'package:conecta/features/redemption/domain/presence.dart';
import 'package:conecta/features/redemption/domain/presence_beacon.dart';
import 'package:conecta/features/redemption/domain/redemption_cart.dart';
import 'package:conecta/features/redemption/domain/redemption_repository.dart';

class BecomeVisible {
  const BecomeVisible(this._repository, this._beacon);

  final RedemptionRepository _repository;
  final PresenceBeacon _beacon;

  Future<Presence> start(RedemptionCart order) async {
    final presence = await _repository.publishPresence(order);

    try {
      await _beacon.start(presence.token);
    } on Exception {
      await _repository.withdrawPresence();
      rethrow;
    }

    return presence;
  }

  Future<void> stop() async {
    await _beacon.stop();
    await _repository.withdrawPresence();
  }
}
