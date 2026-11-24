import 'package:conecta/core/data/models/discount_type_model.dart';
import 'package:conecta/core/data/models/fuel_model.dart';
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
    required this.fuels,
    required this.discountTypes,
  });

  final Json wallet;
  final List<Json> fuelVolumes;
  final List<Json> discounts;
  final List<Json> fuels;
  final List<Json> discountTypes;

  Wallet toEntity() {
    final fuelsById = {
      for (final fuel in fuels.map(FuelModel.fromJson)) fuel.id: fuel,
    };
    final typesById = {
      for (final type in discountTypes)
        if (fuelsById[type['fuel_id']] case final fuel?)
          type['id']! as String: DiscountTypeModel.fromJson(type, fuel),
    };

    return Wallet(
      points: _decimal(wallet['points']),
      fuelVolumes: [
        for (final volume in fuelVolumes)
          if (fuelsById[volume['id']] case final fuel?)
            FuelVolume(
              fuel: fuel.toEntity(),
              liters: _decimal(volume['liters']),
            ),
      ],
      discounts: [
        for (final discount in discounts)
          if (typesById[discount['discount_type_id']] case final type?)
            _discount(discount, type),
      ],
    );
  }

  static Discount _discount(Json json, DiscountTypeModel type) {
    return Discount(
      id: json['id']! as String,
      type: type.toEntity(),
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
