import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/operators/domain/manage_operators.dart';
import 'package:conecta/features/operators/domain/operator_errors.dart';
import 'package:conecta/features/operators/presentation/operator_edit_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/operators_fakes.dart';

void main() {
  late FakeOperatorRepository repository;

  OperatorEditCubit cubit({Exception? failure}) {
    repository = FakeOperatorRepository(failure: failure);

    return OperatorEditCubit(
      manageOperators: ManageOperators(repository),
      operator: sampleOperator(),
    );
  }

  test('starts with the name and the role of the operator', () {
    final edit = cubit();

    expect(edit.state.name, 'João Pereira');
    expect(edit.state.role, Role.attendant);
    expect(edit.state.saved, isNull);
  });

  test('saves the new name and the new role (RF38)', () async {
    final edit = cubit()
      ..enterName('João P. Pereira')
      ..chooseRole(Role.admin);
    final busy = <bool>[];
    final subscription = edit.stream.listen((state) => busy.add(state.isBusy));

    await edit.save();
    await pumpEventQueue();
    await subscription.cancel();

    expect(repository.changes, ['update op-joao João P. Pereira admin']);
    expect(busy, [true, false]);
    expect(edit.state.saved!.name, 'João P. Pereira');
    expect(edit.state.saved!.role, Role.admin);
  });

  test('asks for the name', () async {
    final edit = cubit()..enterName('   ');

    await edit.save();

    expect(repository.changes, isEmpty);
    expect(edit.state.nameError, OperatorEditCubit.missingName);
  });

  test('tells that the administrator does not change the own role', () async {
    final edit = cubit(failure: const OwnAccessUnchangeable());

    await edit.save();

    expect(edit.state.errorMessage, OperatorEditCubit.ownAccess);
    expect(edit.state.saved, isNull);
    expect(edit.state.isBusy, isFalse);
  });

  test('tells when the change fails', () async {
    final edit = cubit(failure: Exception('offline'));

    await edit.save();

    expect(edit.state.errorMessage, OperatorEditCubit.saveFailed);
  });

  test('clears the errors when the name changes', () async {
    final edit = cubit()..enterName('');

    await edit.save();
    edit.enterName('João');

    expect(edit.state.nameError, isNull);
  });
}
