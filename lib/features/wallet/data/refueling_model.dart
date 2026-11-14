import 'package:conecta/core/data/models/fuel_model.dart';
import 'package:conecta/core/domain/refueling.dart';
import 'package:decimal/decimal.dart';

class RefuelingModel {
  const RefuelingModel(this._json, this._fuel);

  final Map<String, Object?> _json;
  final FuelModel _fuel;

  Refueling toEntity() {
    return Refueling(
      saleNumber: _json['id']! as String,
      soldAt: DateTime.parse(_json['sold_at']! as String),
      fuel: _fuel.toEntity(),
      liters: _decimal('liters')!,
      amount: _decimal('amount')!,
      unitPrice: _decimal('unit_price')!,
      points: _decimal('points'),
      creditedAt: switch (_json['credited_at']) {
        final String value => DateTime.parse(value),
        _ => null,
      },
    );
  }

  Decimal? _decimal(String key) {
    final value = _json[key];

    return value == null ? null : Decimal.parse('$value');
  }
}
