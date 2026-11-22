import 'package:conecta/features/access/domain/sign_out.dart';
import 'package:conecta/features/customer_account/domain/delete_account.dart';
import 'package:conecta/features/customer_account/presentation/profile_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit({required this._signOut, required this._deleteAccount})
    : super(const ProfileState());

  static const signOutFailed = 'Não foi possível sair. Tente de novo.';
  static const deletionFailed =
      'Não foi possível excluir a conta. Tente de novo.';

  final SignOut _signOut;
  final DeleteAccount _deleteAccount;

  Future<void> signOut() => _leave(_signOut.execute, signOutFailed);

  Future<void> deleteAccount() =>
      _leave(_deleteAccount.execute, deletionFailed);

  Future<void> _leave(
    Future<void> Function() action,
    String failureMessage,
  ) async {
    emit(const ProfileState(isBusy: true));

    try {
      await action();

      emit(const ProfileState(signedOut: true));
    } on Exception {
      emit(ProfileState(errorMessage: failureMessage));
    }
  }
}
