import 'package:conecta/features/operators/domain/new_operator.dart';

abstract interface class OperatorRepository {
  Future<String> create(NewOperator operator);
}
