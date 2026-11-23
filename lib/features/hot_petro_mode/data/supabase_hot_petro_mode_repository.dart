import 'dart:async';

import 'package:conecta/features/hot_petro_mode/domain/counter_redemption.dart';
import 'package:conecta/features/hot_petro_mode/domain/hot_petro_mode_repository.dart';
import 'package:decimal/decimal.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseHotPetroModeRepository implements HotPetroModeRepository {
  const SupabaseHotPetroModeRepository(this._client);

  static const _completed = 2;

  final SupabaseClient _client;

  @override
  Future<List<CounterRedemption>> todays() async {
    final rows = await _client.rest.rpc<List<dynamic>>('todays_redemptions');

    return [
      for (final row in rows.cast<Map<String, Object?>>())
        CounterRedemption(
          completedAt: DateTime.parse(row['completed_at']! as String),
          customerName: row['customer']! as String,
          points: Decimal.parse('${row['points']}'),
          operatorName: row['operator']! as String,
        ),
    ];
  }

  @override
  Stream<void> changes() {
    late final StreamController<void> controller;
    StreamSubscription<List<Map<String, dynamic>>>? subscription;

    controller = StreamController<void>(
      onListen: () {
        subscription = _client
            .from('redemptions')
            .stream(primaryKey: ['id'])
            .eq('status', _completed)
            .listen((_) => controller.add(null));
      },
      onCancel: () => subscription?.cancel(),
    );

    return controller.stream;
  }
}
