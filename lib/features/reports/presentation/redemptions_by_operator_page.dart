import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/core/presentation/components/error_message.dart';
import 'package:conecta/core/presentation/components/period_section.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/reports/domain/operator_redemption_count.dart';
import 'package:conecta/features/reports/presentation/redemptions_by_operator_cubit.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class RedemptionsByOperatorPage extends StatelessWidget {
  const RedemptionsByOperatorPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<RedemptionsByOperatorCubit>();

    return BlocBuilder<RedemptionsByOperatorCubit, RedemptionsByOperatorState>(
      builder: (context, state) => CupertinoPageScaffold(
        backgroundColor: CupertinoColors.systemGroupedBackground,
        navigationBar: const ConectaNavigationBar(
          title: 'Resgates por operador',
        ),
        child: SafeArea(
          child: ListView(
            children: [
              PeriodSection(
                start: state.period.start,
                end: state.period.end,
                onStart: cubit.chooseStart,
                onEnd: cubit.chooseEnd,
              ),
              if (state.errorMessage case final error?) ErrorMessage(error),
              if (state.counts case final counts?) _Counts(counts),
            ],
          ),
        ),
      ),
    );
  }
}

class _Counts extends StatelessWidget {
  const _Counts(this.counts);

  final List<OperatorRedemptionCount> counts;

  @override
  Widget build(BuildContext context) {
    final secondary = TextStyle(
      color: ConectaTheme.secondaryTextColor.resolveFrom(context),
    );

    return CupertinoListSection.insetGrouped(
      header: const Text('Operadores'),
      children: [
        if (counts.isEmpty)
          CupertinoListTile(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 12),
            title: Text('Nenhum operador no período.', style: secondary),
          ),
        for (final count in counts)
          CupertinoListTile(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 12),
            title: Text(count.name),
            subtitle: Text(count.username, style: secondary),
            additionalInfo: Text(
              count.redemptions == 1
                  ? '1 resgate'
                  : '${count.redemptions} resgates',
              style: secondary,
            ),
          ),
      ],
    );
  }
}
