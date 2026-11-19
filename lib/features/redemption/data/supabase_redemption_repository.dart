import 'package:conecta/features/redemption/domain/counter_customer.dart';
import 'package:conecta/features/redemption/domain/customer_discount.dart';
import 'package:conecta/features/redemption/domain/presence.dart';
import 'package:conecta/features/redemption/domain/redemption_repository.dart';
import 'package:decimal/decimal.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Presence;

class SupabaseRedemptionRepository implements RedemptionRepository {
  const SupabaseRedemptionRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Presence> publishPresence() async {
    final data = await _client.rest.rpc<Map<String, dynamic>>(
      'publish_presence',
    );

    return Presence(
      token: data['token']! as String,
      customerName: data['name']! as String,
      points: Decimal.parse('${data['points']}'),
    );
  }

  @override
  Future<void> withdrawPresence() {
    return _client.rest.rpc<void>('withdraw_presence');
  }

  @override
  Future<CounterCustomer?> identifyPresence(String token) async {
    final data = await _client.rest.rpc<Map<String, dynamic>?>(
      'identify_presence',
      params: {'p_token': token},
    );

    if (data == null) {
      return null;
    }

    return CounterCustomer(
      name: data['name']! as String,
      discounts: [
        for (final discount
            in (data['discounts']! as List<dynamic>)
                .cast<Map<String, dynamic>>())
          CustomerDiscount(
            id: discount['id']! as String,
            amount: Decimal.parse('${discount['amount']}'),
            fuelName: discount['fuel']! as String,
            validUntil: DateTime.parse(discount['valid_until']! as String),
          ),
      ],
    );
  }
}
