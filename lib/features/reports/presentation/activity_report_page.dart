import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/core/presentation/components/error_message.dart';
import 'package:conecta/core/presentation/components/period_section.dart';
import 'package:conecta/features/reports/domain/report_format.dart';
import 'package:conecta/features/reports/presentation/activity_report_cubit.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ActivityReportPage extends StatelessWidget {
  const ActivityReportPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ActivityReportCubit>();

    return BlocBuilder<ActivityReportCubit, ActivityReportState>(
      builder: (context, state) => CupertinoPageScaffold(
        backgroundColor: CupertinoColors.systemGroupedBackground,
        navigationBar: const ConectaNavigationBar(
          title: 'Relatório de movimentação',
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
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: CupertinoSlidingSegmentedControl<ReportFormat>(
                  groupValue: state.format,
                  onValueChanged: (format) => cubit.chooseFormat(format!),
                  children: const {
                    ReportFormat.pdf: _Segment('PDF'),
                    ReportFormat.xlsx: _Segment('XLSX'),
                  },
                ),
              ),
              if (state.errorMessage case final error?) ErrorMessage(error),
              Padding(
                padding: const EdgeInsets.all(16),
                child: CupertinoButton.filled(
                  onPressed: state.isBusy ? null : cubit.generate,
                  child: const Text('Gerar relatório'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: 48, child: Center(child: Text(label)));
  }
}
