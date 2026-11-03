import 'package:conecta/core/domain/fuel.dart';
import 'package:flutter/foundation.dart';

@immutable
class TotemState {
  const TotemState({this.fuels});

  final List<Fuel>? fuels;

  DateTime? get lastUpdate {
    final times = fuels?.map((fuel) => fuel.updatedAt);

    return times == null || times.isEmpty
        ? null
        : times.reduce(
            (first, second) => first.isAfter(second) ? first : second,
          );
  }
}
