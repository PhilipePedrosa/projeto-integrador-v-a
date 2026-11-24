import 'package:conecta/core/presentation/components/brand_logo.dart';
import 'package:conecta/core/presentation/components/redeem_button.dart';
import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/hot_petro_mode/domain/counter_redemption.dart';
import 'package:conecta/features/hot_petro_mode/presentation/hot_petro_mode_cubit.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class HotPetroModePage extends StatelessWidget {
  const HotPetroModePage({
    required this.onRedeem,
    required this.onLeave,
    super.key,
  });

  final VoidCallback onRedeem;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final redemptions = context.watch<HotPetroModeCubit>().state.redemptions;

    return PopScope(
      canPop: false,
      child: CupertinoPageScaffold(
        backgroundColor: CupertinoColors.systemGroupedBackground,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
                child: Row(
                  children: [
                    const BrandLogo(width: 120),
                    const Spacer(),
                    CupertinoButton(
                      minimumSize: const Size.square(48),
                      onPressed: onLeave,
                      child: const Text('Sair do modo'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: redemptions == null
                    ? const Center(child: CupertinoActivityIndicator())
                    : _TodaysRedemptions(redemptions),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: RedeemButton(onPressed: onRedeem),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TodaysRedemptions extends StatelessWidget {
  const _TodaysRedemptions(this.redemptions);

  final List<CounterRedemption> redemptions;

  @override
  Widget build(BuildContext context) {
    final secondary = TextStyle(
      color: ConectaTheme.secondaryTextColor.resolveFrom(context),
      fontSize: 13,
    );

    return ListView(
      children: [
        CupertinoListSection.insetGrouped(
          header: const Text('Resgates de hoje'),
          children: [
            if (redemptions.isEmpty)
              CupertinoListTile(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 12),
                title: Text('Nenhum resgate hoje.', style: secondary),
              ),
            for (final redemption in redemptions)
              CupertinoListTile(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 12),
                leading: Text(
                  formatTime(redemption.completedAt.toLocal()),
                  style: secondary,
                ),
                leadingSize: 44,
                title: Text(redemption.customerName),
                subtitle: Text(
                  'Operador: ${redemption.operatorName}',
                  style: secondary,
                ),
                trailing: Text(
                  '${formatDecimal(redemption.points)} pts',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
