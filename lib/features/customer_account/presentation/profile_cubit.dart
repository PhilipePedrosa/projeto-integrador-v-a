import 'package:conecta/features/access/domain/sign_out.dart';
import 'package:conecta/features/customer_account/presentation/profile_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit({required this._signOut}) : super(const ProfileState());

  final SignOut _signOut;

  Future<void> signOut() async {
    emit(const ProfileState(isBusy: true));

    try {
      await _signOut.execute();

      emit(const ProfileState(signedOut: true));
    } on Exception {
      emit(
        const ProfileState(
          errorMessage: 'Não foi possível sair. Tente de novo.',
        ),
      );
    }
  }
}
