import 'package:conecta/core/domain/discount_type.dart';
import 'package:decimal/decimal.dart';

class Discount {
  const Discount({
    required this.id,
    required this.type,
    required this.amount,
    required this.earnedAt,
    required this.validUntil,
    required this.usedAt,
  });

  final String id;
  final DiscountType type;
  final Decimal amount;
  final DateTime earnedAt;
  final DateTime validUntil;
  final DateTime? usedAt;

  bool isExpired(DateTime now) => !now.isBefore(validUntil);

  bool isAvailable(DateTime now) => usedAt == null && !isExpired(now);
}
