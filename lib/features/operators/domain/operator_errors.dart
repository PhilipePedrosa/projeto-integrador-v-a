enum OperatorField { username, cpf }

final class DuplicatedOperatorField implements Exception {
  const DuplicatedOperatorField(this.field);

  final OperatorField field;
}

final class OwnAccessUnchangeable implements Exception {
  const OwnAccessUnchangeable();
}
