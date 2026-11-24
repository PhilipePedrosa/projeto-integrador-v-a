import 'package:conecta/core/presentation/components/large_title_scaffold.dart';
import 'package:conecta/core/presentation/components/redeem_button.dart';
import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/redemption/domain/operator_redemption.dart';
import 'package:conecta/features/redemption/presentation/attendant_home_cubit.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AttendantHomePage extends StatelessWidget {
  const AttendantHomePage({required this.onRedeem, super.key});

  final VoidCallback onRedeem;

  @override
  Widget build(BuildContext context) {
    return LargeTitleScaffold(
      title: 'Início',
      backgroundColor: CupertinoColors.systemGroupedBackground,
      builder: (context, scrollController, largeTitle) =>
          BlocBuilder<AttendantHomeCubit, AttendantHomeState>(
            builder: (context, state) => CustomScrollView(
              controller: scrollController,
              slivers: [
                largeTitle,
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: RedeemButton(onPressed: onRedeem),
                  ),
                ),
                if (state.redemptions case final redemptions?)
                  SliverToBoxAdapter(child: _TodaysRedemptions(redemptions)),
              ],
            ),
          ),
    );
  }
}

class _TodaysRedemptions extends StatelessWidget {
  const _TodaysRedemptions(this.redemptions);

  final List<OperatorRedemption> redemptions;

  @override
  Widget build(BuildContext context) {
    final secondary = TextStyle(
      color: ConectaTheme.secondaryTextColor.resolveFrom(context),
      fontSize: 13,
    );

    if (redemptions.isEmpty) {
      return CupertinoListSection.insetGrouped(
        header: const Text('Meus resgates de hoje'),
        children: [
          CupertinoListTile(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 12),
            title: Text('Nenhum resgate hoje.', style: secondary),
          ),
        ],
      );
    }

    final total = redemptions.fold(
      Decimal.zero,
      (sum, redemption) => sum + redemption.total,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CupertinoListSection.insetGrouped(
          header: const Text('Meus resgates de hoje'),
          children: [
            for (final redemption in redemptions)
              CupertinoListTile(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 12),
                leading: Text(
                  formatTime(redemption.completedAt.toLocal()),
                  style: secondary,
                ),
                leadingSize: 44,
                title: Text(redemption.customerName),
                subtitle: Text(redemption.items, maxLines: 2, style: secondary),
                trailing: Text(
                  formatDecimal(redemption.total),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 36),
          child: Text(
            '${redemptions.length} '
            '${redemptions.length == 1 ? 'resgate' : 'resgates'}, '
            '${formatDecimal(total)} pontos no total.',
            style: secondary,
          ),
        ),
      ],
    );
  }
}
