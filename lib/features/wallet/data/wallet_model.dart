import 'package:conecta/core/domain/discount.dart';
import 'package:conecta/core/domain/fuel_volume.dart';
import 'package:conecta/core/domain/wallet.dart';
import 'package:decimal/decimal.dart';

typedef Json = Map<String, Object?>;

class WalletModel {
  const WalletModel({
    required this.wallet,
    required this.fuelVolumes,
    required this.discounts,
  });

  final Json wallet;
  final List<Json> fuelVolumes;
  final List<Json> discounts;

  Wallet toEntity() {
    return Wallet(
      points: _decimal(wallet['points']),
      fuelVolumes: [
        for (final volume in fuelVolumes)
          FuelVolume(liters: _decimal(volume['liters'])),
      ],
      discounts: [for (final discount in discounts) _discount(discount)],
    );
  }

  static Discount _discount(Json json) {
    return Discount(
      amount: _decimal(json['amount']),
      earnedAt: DateTime.parse(json['earned_at']! as String),
      validUntil: DateTime.parse(json['valid_until']! as String),
      usedAt: _dateTime(json['used_at']),
    );
  }

  static Decimal _decimal(Object? value) => Decimal.parse('$value');

  static DateTime? _dateTime(Object? value) {
    return value == null ? null : DateTime.parse(value as String);
  }
}
