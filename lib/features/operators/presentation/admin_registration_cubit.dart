import 'package:conecta/core/domain/cpf.dart';
import 'package:conecta/features/operators/domain/operator_errors.dart';
import 'package:conecta/features/operators/domain/register_admin.dart';
import 'package:conecta/features/operators/presentation/admin_registration_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AdminRegistrationCubit extends Cubit<AdminRegistrationState> {
  AdminRegistrationCubit({required this._registerAdmin})
    : super(const AdminRegistrationState());

  static final _username = RegExp(r'^[a-z][a-z0-9._-]{2,29}$');

  final RegisterAdmin _registerAdmin;

  void enterUsername(String username) {
    emit(state.copyWith(username: username));
  }

  void enterName(String name) => emit(state.copyWith(name: name));

  void enterCpf(String cpf) => emit(state.copyWith(cpf: cpf));

  Future<void> register() async {
    final username = state.username.trim().toLowerCase();
    final name = state.name.trim();
    final cpf = Cpf(state.cpf);
    final validUsername = _username.hasMatch(username);

    if (!validUsername || name.isEmpty || !cpf.isValid()) {
      emit(
        state.copyWith(
          usernameError: validUsername
              ? null
              : 'Use de 3 a 30 letras minúsculas, números, ponto, hífen ou '
                    'sublinhado, começando por uma letra.',
          nameError: name.isEmpty ? 'Informe o nome.' : null,
          cpfError: cpf.isValid() ? null : 'Informe um CPF válido.',
        ),
      );

      return;
    }

    emit(state.copyWith(isBusy: true));

    try {
      final password = await _registerAdmin.execute(
        username: username,
        name: name,
        cpf: cpf,
      );

      emit(state.copyWith(isBusy: false, temporaryPassword: password));
    } on DuplicatedOperatorField catch (error) {
      emit(
        state.copyWith(
          isBusy: false,
          usernameError: error.field == OperatorField.username
              ? 'Este nome de usuário já pertence a outro operador.'
              : null,
          cpfError: error.field == OperatorField.cpf
              ? 'Este CPF já pertence a outro operador.'
              : null,
        ),
      );
    } on Exception {
      emit(
        state.copyWith(
          isBusy: false,
          errorMessage: 'Não foi possível cadastrar. Tente de novo.',
        ),
      );
    }
  }
}
