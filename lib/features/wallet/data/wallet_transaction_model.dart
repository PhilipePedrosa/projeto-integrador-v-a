import 'package:conecta/core/domain/transaction_type.dart';
import 'package:conecta/core/domain/wallet_transaction.dart';
import 'package:decimal/decimal.dart';

class WalletTransactionModel {
  const WalletTransactionModel(this._json);

  final Map<String, Object?> _json;

  WalletTransaction toEntity() {
    return WalletTransaction(
      type: TransactionType.values[(_json['type']! as int) - 1],
      points: _decimal(_json['points']),
      liters: _decimal(_json['liters']),
      description: _json['description']! as String,
      occurredAt: DateTime.parse(_json['occurred_at']! as String),
    );
  }

  static Decimal? _decimal(Object? value) {
    return value == null ? null : Decimal.parse('$value');
  }
}
