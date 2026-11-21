import 'package:conecta/features/redemption/domain/counter_customer.dart';
import 'package:conecta/features/redemption/domain/presence_scanner.dart';
import 'package:conecta/features/redemption/domain/presence_sighting.dart';
import 'package:conecta/features/redemption/domain/redemption_repository.dart';

class FindNearbyCustomers {
  const FindNearbyCustomers(this._scanner, this._repository);

  final PresenceScanner _scanner;
  final RedemptionRepository _repository;

  Stream<PresenceSighting> sightings() => _scanner.scan();

  Future<CounterCustomer?> identify(String token) {
    return _repository.identifyPresence(token);
  }
}
