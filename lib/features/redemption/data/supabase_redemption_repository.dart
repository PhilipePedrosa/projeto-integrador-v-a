import 'dart:async';

import 'package:conecta/features/redemption/domain/confirmation_result.dart';
import 'package:conecta/features/redemption/domain/counter_customer.dart';
import 'package:conecta/features/redemption/domain/incoming_redemption.dart';
import 'package:conecta/features/redemption/domain/operator_redemption.dart';
import 'package:conecta/features/redemption/domain/presence.dart';
import 'package:conecta/features/redemption/domain/presence_pairing.dart';
import 'package:conecta/features/redemption/domain/receipt.dart';
import 'package:conecta/features/redemption/domain/receipt_item.dart';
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
  static const _pairingRefused = 'P0003';

  final SupabaseClient _client;

  @override
  Future<Presence> publishPresence(RedemptionCart order) async {
    final data = await _client.rest.rpc<Map<String, dynamic>>(
      'publish_presence',
      params: {
        'p_items': [
          for (final (product, quantity) in order.products)
            {'product_id': product.id, 'quantity': quantity},
          for (final discount in order.discounts) {'discount_id': discount.id},
        ],
      },
    );

    return Presence(
      token: data['token']! as String,
      customerName: data['name']! as String,
      points: Decimal.parse('${data['points']}'),
    );
  }

  @override
  Future<void> withdrawPresence() async {
    await _client.rest.rpc<void>('withdraw_presence');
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
      items: _items(data['items']! as List<dynamic>),
      total: Decimal.parse('${data['total']}'),
    );
  }

  @override
  Future<void> pairPresence(RedemptionOperator operator, String token) async {
    try {
      await _rest(operator)
          .rpc<dynamic>('pair_presence', params: {'p_token': token});
    } on PostgrestException catch (error) {
      throw switch (error.code) {
        _customerGone => const CustomerGone(),
        _pairingRefused => const CustomerBusy(),
        _ => error,
      };
    }
  }

  @override
  Future<void> unpairPresence(RedemptionOperator operator, String token) async {
    await _rest(operator)
        .rpc<void>('unpair_presence', params: {'p_token': token});
  }

  @override
  Future<void> touchPairing(RedemptionOperator operator, String token) async {
    await _rest(operator)
        .rpc<void>('touch_pairing', params: {'p_token': token});
  }

  @override
  Future<void> acknowledgePairing() async {
    await _client.rest.rpc<void>('acknowledge_pairing');
  }

  @override
  Future<void> releasePairing() async {
    await _client.rest.rpc<void>('release_pairing');
  }

  @override
  Future<void> touchPresence() async {
    await _client.rest.rpc<void>('touch_presence');
  }

  @override
  Stream<PresencePairing?> watchPresence(String token) {
    late StreamSubscription<List<Map<String, dynamic>>> changes;
    late final StreamController<PresencePairing?> pairings;

    pairings = StreamController(
      onListen: () {
        changes = _client
            .from('redemption_presences')
            .stream(primaryKey: ['token'])
            .eq('token', token)
            .listen(
              (rows) => pairings.add(switch (rows.firstOrNull) {
                final row? => _pairing(row),
                null => null,
              }),
              onError: pairings.addError,
              onDone: pairings.close,
            );
      },
      onCancel: () => changes.cancel(),
    );

    return pairings.stream;
  }

  static PresencePairing _pairing(Map<String, dynamic> row) {
    return PresencePairing(
      operatorId: row['operator_id'] as String?,
      operatorName: row['operator_name'] as String?,
      acknowledged: row['acknowledged_at'] != null,
      requested: row['requested_at'] != null,
      customerSeenAt: DateTime.parse(row['customer_seen_at']! as String),
      operatorSeenAt: switch (row['operator_seen_at']) {
        final String seen => DateTime.parse(seen),
        _ => null,
      },
    );
  }

  @override
  Future<String> requestRedemption(
    RedemptionOperator operator,
    String token,
  ) async {
    try {
      return await _rest(operator)
          .rpc<String>('request_redemption', params: {'p_token': token});
    } on PostgrestException catch (error) {
      if (error.code == _customerGone) {
        throw const CustomerGone();
      }

      if (error.code == _pairingRefused) {
        throw const NotPaired();
      }

      rethrow;
    }
  }

  @override
  Future<void> cancelRedemption(RedemptionOperator operator, String id) async {
    await _rest(operator).rpc<void>('cancel_redemption', params: {'p_id': id});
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

  @override
  Stream<String> watchIncoming() {
    late StreamSubscription<List<Map<String, dynamic>>> changes;
    late final StreamController<String> ids;
    final seen = <String>{};

    ids = StreamController(
      onListen: () {
        changes = _client
            .from('redemptions')
            .stream(primaryKey: ['id'])
            .eq('status', 1)
            .listen(
              (rows) {
                for (final row in rows) {
                  final id = row['id']! as String;

                  if (seen.add(id)) {
                    ids.add(id);
                  }
                }
              },
              onError: ids.addError,
              onDone: ids.close,
            );
      },
      onCancel: () => changes.cancel(),
    );

    return ids.stream;
  }

  @override
  Future<IncomingRedemption> incomingRedemption(String id) async {
    final data = await _client.rest.rpc<Map<String, dynamic>>(
      'redemption_request',
      params: {'p_id': id},
    );

    return IncomingRedemption(
      id: data['id']! as String,
      operatorName: data['operator']! as String,
      items: _items(data['items']! as List<dynamic>),
      total: Decimal.parse('${data['total']}'),
      balance: Decimal.parse('${data['balance']}'),
    );
  }

  @override
  Future<ConfirmationResult> confirmRedemption(String id) async {
    final data = await _client.rest.rpc<Map<String, dynamic>>(
      'confirm_redemption',
      params: {'p_id': id},
    );

    return data['status'] == 'completed'
        ? Completed(_receipt(data))
        : NotCompleted(data['reason']! as String);
  }

  @override
  Future<void> refuseRedemption(String id) async {
    await _client.rest.rpc<void>('refuse_redemption', params: {'p_id': id});
  }

  @override
  Future<Receipt> receipt(String id) async {
    return _receipt(
      await _client.rest.rpc<Map<String, dynamic>>(
        'redemption_receipt',
        params: {'p_id': id},
      ),
    );
  }

  @override
  Future<List<OperatorRedemption>> myRedemptionsToday() async {
    final rows = await _client.rest.rpc<List<dynamic>>('my_redemptions_today');

    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        OperatorRedemption(
          customerName: row['customer']! as String,
          total: Decimal.parse('${row['total']}'),
          items: row['items']! as String,
          completedAt: DateTime.parse(row['completed_at']! as String),
        ),
    ];
  }

  static Receipt _receipt(Map<String, dynamic> data) {
    return Receipt(
      number: data['number']! as int,
      completedAt: DateTime.parse(data['completed_at']! as String),
      customerName: data['customer']! as String,
      operatorName: data['operator']! as String,
      items: _items(data['items']! as List<dynamic>),
      total: Decimal.parse('${data['total']}'),
    );
  }

  static List<ReceiptItem> _items(List<dynamic> items) {
    return [
      for (final item in items.cast<Map<String, dynamic>>())
        ReceiptItem(
          description: item['description']! as String,
          quantity: item['quantity']! as int,
          points: Decimal.parse('${item['points']}'),
        ),
    ];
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
