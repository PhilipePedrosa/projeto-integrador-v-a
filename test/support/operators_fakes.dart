import 'package:conecta/features/operators/domain/new_operator.dart';
import 'package:conecta/features/operators/domain/operator_repository.dart';

class FakeOperatorRepository implements OperatorRepository {
  FakeOperatorRepository({this.failure});

  final Exception? failure;
  final created = <NewOperator>[];

  @override
  Future<String> create(NewOperator operator) async {
    created.add(operator);

    if (failure case final failure?) {
      throw failure;
    }

    return '123123';
  }
}
