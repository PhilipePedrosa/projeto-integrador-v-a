import 'package:conecta/features/redemption/domain/redemption_operator.dart';

abstract interface class OperatorAccess {
  Future<List<RedemptionOperator>> activeOperators();

  Future<RedemptionOperator> authenticate(
    RedemptionOperator operator,
    String password,
  );

  Future<void> release(RedemptionOperator operator);
}
