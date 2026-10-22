import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/customer_account/presentation/profile_cubit.dart';
import 'package:conecta/features/customer_account/presentation/profile_state.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({required this.onSignedOut, super.key});

  final VoidCallback onSignedOut;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProfileCubit, ProfileState>(
      listenWhen: (previous, current) => current.signedOut,
      listener: (context, state) => onSignedOut(),
      builder: (context, state) {
        return CupertinoPageScaffold(
          navigationBar: const CupertinoNavigationBar(middle: Text('Perfil')),
          child: SafeArea(
            child: ListView(
              children: [
                CupertinoListSection.insetGrouped(
                  children: [
                    CupertinoButton(
                      minimumSize: const Size.square(48),
                      onPressed: state.isBusy
                          ? null
                          : context.read<ProfileCubit>().signOut,
                      child: const Text('Sair'),
                    ),
                  ],
                ),
                if (state.errorMessage case final message?)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 36),
                    child: Text(
                      message,
                      style: TextStyle(
                        color: ConectaTheme.errorColor.resolveFrom(context),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
