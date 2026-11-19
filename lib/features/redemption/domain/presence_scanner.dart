import 'package:conecta/features/redemption/domain/presence_sighting.dart';

abstract interface class PresenceScanner {
  Stream<PresenceSighting> scan();
}
