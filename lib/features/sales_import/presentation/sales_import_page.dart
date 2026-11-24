import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/core/presentation/components/error_message.dart';
import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/sales_import/domain/sales_import.dart';
import 'package:conecta/features/sales_import/domain/sales_sheet.dart';
import 'package:conecta/features/sales_import/presentation/import_period.dart';
import 'package:conecta/features/sales_import/presentation/sales_import_cubit.dart';
import 'package:conecta/features/sales_import/presentation/sales_import_state.dart';
import 'package:conecta/features/sales_import/presentation/sales_import_summary_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SalesImportPage extends StatelessWidget {
  const SalesImportPage({
    required this.onFinished,
    this.now = DateTime.now,
    super.key,
  });

  final VoidCallback onFinished;
  final DateTime Function() now;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SalesImportCubit, SalesImportState>(
      listenWhen: (previous, current) => previous.result != current.result,
      listener: (context, state) => Navigator.of(context).push(
        CupertinoPageRoute<void>(
          builder: (_) => SalesImportSummaryPage(
            result: state.result!,
            lineCount: state.sheet!.rows.length,
            now: now,
            onFinished: onFinished,
          ),
        ),
      ),
      builder: (context, state) {
        final cubit = context.read<SalesImportCubit>();
        final today = now();
        final secondary = TextStyle(
          color: ConectaTheme.secondaryTextColor.resolveFrom(context),
          fontSize: 13,
        );

        return CupertinoPageScaffold(
          backgroundColor: CupertinoColors.systemGroupedBackground,
          navigationBar: const ConectaNavigationBar(title: 'Importação'),
          child: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    children: [
                      CupertinoListSection.insetGrouped(
                        header: const Text('Planilha de vendas'),
                        footer: Text(
                          'A planilha pode conter vendas de qualquer período. '
                          'As vendas sem CPF ou CNPJ e as vendas já '
                          'registradas são ignoradas.',
                          style: secondary,
                        ),
                        children: switch (state.sheet) {
                          null => [
                            CupertinoListTile(
                              title: CupertinoButton(
                                padding: EdgeInsets.zero,
                                minimumSize: const Size.square(48),
                                onPressed: cubit.pickFile,
                                child: const Text('Escolher planilha'),
                              ),
                            ),
                          ],
                          final sheet => _sheetRows(sheet, cubit, today),
                        },
                      ),
                      if (state.errorMessage case final message?)
                        ErrorMessage(message),
                      if (state.recentImports.isNotEmpty)
                        CupertinoListSection.insetGrouped(
                          header: const Text('Últimas importações'),
                          children: [
                            for (final item in state.recentImports)
                              _RecentImport(item, today: today),
                          ],
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: double.infinity,
                    child: CupertinoButton.filled(
                      onPressed: state.sheet == null || state.isBusy
                          ? null
                          : cubit.import,
                      child: const Text('Importar'),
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

  static List<Widget> _sheetRows(
    SalesSheet sheet,
    SalesImportCubit cubit,
    DateTime today,
  ) {
    final lines = sheet.rows.length;

    return [
      CupertinoListTile(
        leading: const Icon(CupertinoIcons.doc),
        title: Text(sheet.fileName),
        subtitle: Text(lines == 1 ? '1 linha' : '$lines linhas'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: const Size.square(48),
          onPressed: cubit.pickFile,
          child: const Text('Trocar'),
        ),
      ),
      CupertinoListTile(
        title: const Text('Período encontrado'),
        trailing: Text(formatPeriod(sheet.periodStart, sheet.periodEnd, today)),
      ),
    ];
  }
}

class _RecentImport extends StatelessWidget {
  const _RecentImport(this.item, {required this.today});

  final SalesImport item;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final importedAt = item.importedAt.toLocal();

    return CupertinoListTile(
      title: Text(formatPeriod(item.periodStart, item.periodEnd, today)),
      subtitle: Text(
        'Importada em ${formatDate(importedAt)}, às ${formatTime(importedAt)}',
        style: TextStyle(
          color: ConectaTheme.secondaryTextColor.resolveFrom(context),
        ),
      ),
    );
  }
}
