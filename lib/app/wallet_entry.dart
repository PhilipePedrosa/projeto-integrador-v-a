import 'package:conecta/app/app_dependencies.dart';
import 'package:conecta/features/wallet/presentation/wallet_cubit.dart';
import 'package:conecta/features/wallet/presentation/wallet_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class WalletEntry extends StatelessWidget {
  const WalletEntry({required this.onRedeem, super.key});

  final VoidCallback onRedeem;

  @override
  Widget build(BuildContext context) {
    final dependencies = context.read<AppDependencies>();

    return BlocProvider(
      create: (_) =>
          WalletCubit(walletRepository: dependencies.walletRepository)..load(),
      child: WalletPage(onRedeem: onRedeem),
    );
  }
}
