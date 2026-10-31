import 'package:conecta/core/domain/cpf.dart';
import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/operators/domain/operator_errors.dart';
import 'package:conecta/features/operators/domain/register_operator.dart';
import 'package:conecta/features/operators/presentation/operator_registration_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class OperatorRegistrationCubit extends Cubit<OperatorRegistrationState> {
  OperatorRegistrationCubit({
    required this._registerOperator,
    Role role = Role.attendant,
  }) : super(OperatorRegistrationState(role: role));

  static final _username = RegExp(r'^[a-z][a-z0-9._-]{2,29}$');

  final RegisterOperator _registerOperator;

  void chooseRole(Role role) => emit(state.copyWith(role: role));

  void enterUsername(String username) {
    emit(state.copyWith(username: username));
  }

  void enterName(String name) => emit(state.copyWith(name: name));

  void enterCpf(String cpf) => emit(state.copyWith(cpf: cpf));

  Future<void> register() async {
    final username = state.username.trim().toLowerCase();
    final name = state.name.trim();
    final cpf = Cpf(state.cpf);
    final invalid = _invalidFields(username, name, cpf);

    if (invalid != null) {
      emit(invalid);

      return;
    }

    emit(state.copyWith(isBusy: true));

    try {
      final password = await _registerOperator.execute(
        username: username,
        name: name,
        cpf: cpf,
        role: state.role,
      );

      emit(state.copyWith(isBusy: false, temporaryPassword: password));
    } on DuplicatedOperatorField catch (error) {
      emit(_duplicated(error.field));
    } on Exception {
      emit(
        state.copyWith(
          isBusy: false,
          errorMessage: 'Não foi possível cadastrar. Tente de novo.',
        ),
      );
    }
  }

  OperatorRegistrationState? _invalidFields(
    String username,
    String name,
    Cpf cpf,
  ) {
    final validUsername = _username.hasMatch(username);

    if (validUsername && name.isNotEmpty && cpf.isValid()) {
      return null;
    }

    return state.copyWith(
      usernameError: validUsername
          ? null
          : 'Use de 3 a 30 letras minúsculas, números, ponto, hífen ou '
                'sublinhado, começando por uma letra.',
      nameError: name.isEmpty ? 'Informe o nome.' : null,
      cpfError: cpf.isValid() ? null : 'Informe um CPF válido.',
    );
  }

  OperatorRegistrationState _duplicated(OperatorField field) {
    return state.copyWith(
      isBusy: false,
      usernameError: field == OperatorField.username
          ? 'Este nome de usuário já pertence a outro operador.'
          : null,
      cpfError: field == OperatorField.cpf
          ? 'Este CPF já pertence a outro operador.'
          : null,
    );
  }
}
