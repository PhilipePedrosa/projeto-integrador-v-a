import 'package:conecta/features/redemption/domain/presence.dart';

abstract interface class RedemptionRepository {
  Future<Presence> publishPresence();

  Future<void> withdrawPresence();
}
