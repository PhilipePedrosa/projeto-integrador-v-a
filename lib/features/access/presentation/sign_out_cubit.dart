import 'package:conecta/features/access/domain/sign_out.dart';
import 'package:conecta/features/access/presentation/sign_out_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SignOutCubit extends Cubit<SignOutState> {
  SignOutCubit({required this._signOut}) : super(const SignOutState());

  final SignOut _signOut;

  Future<void> signOut() async {
    emit(const SignOutState(isBusy: true));

    try {
      await _signOut.execute();

      emit(const SignOutState(signedOut: true));
    } on Exception {
      emit(
        const SignOutState(
          errorMessage: 'Não foi possível sair. Tente de novo.',
        ),
      );
    }
  }
}
