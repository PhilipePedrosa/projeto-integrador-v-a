import 'package:conecta/core/domain/password.dart';
import 'package:conecta/features/redemption/domain/operator_access.dart';
import 'package:conecta/features/redemption/domain/operator_access_errors.dart';
import 'package:conecta/features/redemption/domain/redemption_operator.dart';

class ChooseRedemptionOperator {
  const ChooseRedemptionOperator(this._access);

  final OperatorAccess _access;

  Future<List<RedemptionOperator>> operators() => _access.activeOperators();

  Future<RedemptionOperator> confirm(
    RedemptionOperator operator,
    String password,
  ) async {
    try {
      Password.create(password);
    } on FormatException {
      throw const WrongOperatorPassword();
    }

    return _access.authenticate(operator, password);
  }

  Future<void> release(RedemptionOperator operator) async {
    if (operator.accessToken != null) {
      await _access.release(operator);
    }
  }
}
