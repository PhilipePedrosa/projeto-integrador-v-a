import 'package:conecta/core/domain/cpf.dart';
import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/operators/domain/new_operator.dart';
import 'package:conecta/features/operators/domain/operator.dart';
import 'package:conecta/features/operators/domain/operator_repository.dart';

Operator sampleOperator({
  String id = 'op-joao',
  String username = 'joao.frentista',
  String name = 'João Pereira',
  Role role = Role.attendant,
  bool active = true,
  bool temporaryPassword = false,
}) {
  return Operator(
    id: id,
    username: username,
    name: name,
    cpf: Cpf('111.444.777-35'),
    role: role,
    active: active,
    temporaryPassword: temporaryPassword,
    createdAt: DateTime(2026, 9, 5, 9),
  );
}

final sampleOperators = [
  sampleOperator(
    id: 'op-ana',
    username: 'ana.lima',
    name: 'Ana Lima',
    role: Role.admin,
  ),
  sampleOperator(),
  sampleOperator(
    id: 'op-rafael',
    username: 'rafael.d',
    name: 'Rafael Dias',
    temporaryPassword: true,
  ),
  sampleOperator(
    id: 'op-carlos',
    username: 'carlos.m',
    name: 'Carlos Mendes',
    active: false,
  ),
];

class FakeOperatorRepository implements OperatorRepository {
  FakeOperatorRepository({
    this.failure,
    this.listFailure,
    List<Operator>? operators,
  }) : operators = operators ?? [...sampleOperators];

  Exception? failure;
  Exception? listFailure;
  List<Operator> operators;
  final created = <NewOperator>[];
  final changes = <String>[];

  @override
  Future<String> create(NewOperator operator) async {
    created.add(operator);

    if (failure case final failure?) {
      throw failure;
    }

    return '123123';
  }

  @override
  Future<List<Operator>> list({required bool active}) async {
    if (listFailure case final failure?) {
      throw failure;
    }

    return operators.where((operator) => operator.active == active).toList();
  }

  @override
  Future<void> update(
    String id, {
    required String name,
    required Role role,
  }) async {
    _fail();
    changes.add('update $id $name ${role.name}');
    _replace(id, (operator) => operator.copyWith(name: name, role: role));
  }

  @override
  Future<void> setActive(String id, {required bool active}) async {
    _fail();
    changes.add('${active ? 'reactivate' : 'inactivate'} $id');
    _replace(id, (operator) => operator.copyWith(active: active));
  }

  @override
  Future<String> resetPassword(String id) async {
    _fail();
    changes.add('reset $id');

    return '123123';
  }

  void _fail() {
    if (failure case final failure?) {
      throw failure;
    }
  }

  void _replace(String id, Operator Function(Operator operator) change) {
    operators = [
      for (final operator in operators)
        operator.id == id ? change(operator) : operator,
    ];
  }
}
