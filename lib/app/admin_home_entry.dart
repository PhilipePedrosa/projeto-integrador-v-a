import 'package:conecta/app/app_dependencies.dart';
import 'package:conecta/features/sales_import/domain/import_sales.dart';
import 'package:conecta/features/sales_import/presentation/admin_home_page.dart';
import 'package:conecta/features/sales_import/presentation/sales_import_cubit.dart';
import 'package:conecta/features/sales_import/presentation/sales_import_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AdminHomeEntry extends StatelessWidget {
  const AdminHomeEntry({super.key});

  @override
  Widget build(BuildContext context) {
    return AdminHomePage(onOpenSalesImport: () => _openSalesImport(context));
  }

  static void _openSalesImport(BuildContext context) {
    final dependencies = context.read<AppDependencies>();
    final navigator = Navigator.of(context);

    navigator.push(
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
  }
}
