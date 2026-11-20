import 'dart:async';

import 'package:conecta/features/redemption/domain/counter_customer.dart';
import 'package:conecta/features/redemption/domain/customer_discount.dart';
import 'package:conecta/features/redemption/domain/presence.dart';
import 'package:conecta/features/redemption/domain/redemption_cart.dart';
import 'package:conecta/features/redemption/domain/redemption_errors.dart';
import 'package:conecta/features/redemption/domain/redemption_operator.dart';
import 'package:conecta/features/redemption/domain/redemption_outcome.dart';
import 'package:conecta/features/redemption/domain/redemption_repository.dart';
import 'package:conecta/features/redemption/domain/redemption_status.dart';
import 'package:decimal/decimal.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Presence;

class SupabaseRedemptionRepository implements RedemptionRepository {
  const SupabaseRedemptionRepository(this._client);

  static const _customerGone = 'P0002';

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

  @override
  Future<String> requestRedemption(
    RedemptionOperator operator,
    String token,
    RedemptionCart cart,
  ) async {
    try {
      return await _rest(operator).rpc<String>(
        'request_redemption',
        params: {
          'p_token': token,
          'p_items': [
            for (final (product, quantity) in cart.products)
              {'product_id': product.id, 'quantity': quantity},
            for (final discount in cart.discounts) {'discount_id': discount.id},
          ],
        },
      );
    } on PostgrestException catch (error) {
      if (error.code == _customerGone) {
        throw const CustomerGone();
      }

      rethrow;
    }
  }

  @override
  Future<void> cancelRedemption(RedemptionOperator operator, String id) {
    return _rest(operator).rpc<void>('cancel_redemption', params: {'p_id': id});
  }

  @override
  Stream<RedemptionOutcome> watchRedemption(String id) {
    late StreamSubscription<List<Map<String, dynamic>>> changes;
    late final StreamController<RedemptionOutcome> outcomes;

    outcomes = StreamController(
      onListen: () {
        changes = _client
            .from('redemptions')
            .stream(primaryKey: ['id'])
            .eq('id', id)
            .listen(
              (rows) {
                if (rows.firstOrNull case final row?) {
                  outcomes.add(
                    RedemptionOutcome(
                      status:
                          RedemptionStatus.values[(row['status']! as int) - 1],
                      reason: row['reason'] as String?,
                    ),
                  );
                }
              },
              onError: outcomes.addError,
              onDone: outcomes.close,
            );
      },
      onCancel: () => changes.cancel(),
    );

    return outcomes.stream;
  }

  PostgrestClient _rest(RedemptionOperator operator) {
    final base = _client.rest;

    return switch (operator.accessToken) {
      final token? => PostgrestClient(
        base.url,
        headers: {...base.headers, 'Authorization': 'Bearer $token'},
        httpClient: base.httpClient,
      ),
      null => base,
    };
  }
}
