import 'package:conecta/core/domain/transaction_type.dart';
import 'package:decimal/decimal.dart';

class WalletTransaction {
  const WalletTransaction({
    required this.type,
    required this.points,
    required this.liters,
    required this.description,
    required this.occurredAt,
  });

  final TransactionType type;
  final Decimal? points;
  final Decimal? liters;
  final String description;
  final DateTime occurredAt;
}
