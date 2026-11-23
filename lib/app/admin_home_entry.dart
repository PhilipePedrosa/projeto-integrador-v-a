import 'package:conecta/app/app_dependencies.dart';
import 'package:conecta/app/operator_redemption.dart';
import 'package:conecta/features/reports/data/document_activity_report_renderer.dart';
import 'package:conecta/features/reports/domain/count_redemptions_by_operator.dart';
import 'package:conecta/features/reports/domain/generate_activity_report.dart';
import 'package:conecta/features/reports/presentation/activity_report_cubit.dart';
import 'package:conecta/features/reports/presentation/activity_report_page.dart';
import 'package:conecta/features/reports/presentation/redemptions_by_operator_cubit.dart';
import 'package:conecta/features/reports/presentation/redemptions_by_operator_page.dart';
import 'package:conecta/features/sales_import/domain/check_weekly_import.dart';
import 'package:conecta/features/sales_import/domain/import_sales.dart';
import 'package:conecta/features/sales_import/presentation/admin_home_cubit.dart';
import 'package:conecta/features/sales_import/presentation/admin_home_page.dart';
import 'package:conecta/features/sales_import/presentation/sales_import_cubit.dart';
import 'package:conecta/features/sales_import/presentation/sales_import_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AdminHomeEntry extends StatelessWidget {
  const AdminHomeEntry({super.key});

  @override
  Widget build(BuildContext context) {
    final dependencies = context.read<AppDependencies>();

    return BlocProvider(
      create: (_) => AdminHomeCubit(
        checkWeeklyImport: CheckWeeklyImport(
          dependencies.salesImportRepository,
          dependencies.importReminder,
        ),
      )..load(),
      child: Builder(
        builder: (context) => AdminHomePage(
          onOpenSalesImport: () => _openSalesImport(
            context,
            dependencies,
            context.read<AdminHomeCubit>(),
          ),
          onOpenRedemptionsByOperator: () => Navigator.of(context).push(
            CupertinoPageRoute<void>(
              builder: (_) => BlocProvider(
                create: (_) => RedemptionsByOperatorCubit(
                  countRedemptionsByOperator: CountRedemptionsByOperator(
                    dependencies.reportsRepository,
                  ),
                )..load(),
                child: const RedemptionsByOperatorPage(),
              ),
            ),
          ),
          onOpenActivityReport: () => Navigator.of(context).push(
            CupertinoPageRoute<void>(
              builder: (_) => BlocProvider(
                create: (_) => ActivityReportCubit(
                  generateActivityReport: GenerateActivityReport(
                    dependencies.reportsRepository,
                    const DocumentActivityReportRenderer(),
                    dependencies.reportSharer,
                  ),
                ),
                child: const ActivityReportPage(),
              ),
            ),
          ),
          onRedeem: () => openOperatorRedemption(context),
        ),
      ),
    );
  }

  static Future<void> _openSalesImport(
    BuildContext context,
    AppDependencies dependencies,
    AdminHomeCubit home,
  ) async {
    final navigator = Navigator.of(context);

    await navigator.push(
      CupertinoPageRoute<void>(
        builder: (_) => BlocProvider(
          create: (_) => SalesImportCubit(
            importSales: ImportSales(dependencies.salesImportRepository),
            picker: dependencies.salesSheetPicker,
            reader: dependencies.salesSheetReader,
          )..load(),
          child: SalesImportPage(
            onFinished: () => navigator.popUntil((route) => route.isFirst),
          ),
        ),
      ),
    );
    await home.load();
  }
}
