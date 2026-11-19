import 'package:conecta/features/redemption/domain/counter_customer.dart';
import 'package:conecta/features/redemption/domain/nearby_customer.dart';

class NearbyCustomers {
  NearbyCustomers({
    this.window = 10,
    this.timeout = const Duration(seconds: 5),
  });

  final int window;
  final Duration timeout;
  final _readings = <String, List<int>>{};
  final _lastSeen = <String, DateTime>{};
  final _customers = <String, CounterCustomer?>{};
  final _pending = <String>{};

  void see(String token, int rssi, DateTime at) {
    final readings = _readings.putIfAbsent(token, () => [])..add(rssi);

    if (readings.length > window) {
      readings.removeAt(0);
    }

    _lastSeen[token] = at;
  }

  bool needsIdentification(String token) {
    return !_customers.containsKey(token) && !_pending.contains(token);
  }

  void markPending(String token) => _pending.add(token);

  void identify(String token, CounterCustomer? customer) {
    _pending.remove(token);
    _customers[token] = customer;
  }

  List<NearbyCustomer> list(DateTime now) {
    return [
      for (final MapEntry(key: token, value: customer) in _customers.entries)
        if (customer != null && _isVisible(token, now))
          NearbyCustomer(
            token: token,
            name: customer.name,
            discounts: customer.discounts,
            signal: _average(token),
          ),
    ]..sort((first, second) => second.signal.compareTo(first.signal));
  }

  bool _isVisible(String token, DateTime now) {
    final lastSeen = _lastSeen[token];

    return lastSeen != null && now.difference(lastSeen) <= timeout;
  }

  double _average(String token) {
    final readings = _readings[token]!;

    return readings.reduce((sum, rssi) => sum + rssi) / readings.length;
  }
}
