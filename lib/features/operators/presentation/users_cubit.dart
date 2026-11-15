import 'package:conecta/features/operators/domain/manage_operators.dart';
import 'package:conecta/features/operators/presentation/users_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class UsersCubit extends Cubit<UsersState> {
  UsersCubit({required this._manageOperators}) : super(const UsersState());

  static const loadFailed =
      'Não foi possível carregar os operadores. Tente de novo.';

  final ManageOperators _manageOperators;

  Future<void> chooseSituation({required bool active}) {
    emit(UsersState(active: active));

    return load();
  }

  Future<void> load() async {
    final active = state.active;

    try {
      final operators = await _manageOperators.list(active: active);

      emit(UsersState(active: active, operators: operators));
    } on Exception {
      emit(UsersState(active: active, errorMessage: loadFailed));
    }
  }
}
