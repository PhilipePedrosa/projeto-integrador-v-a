import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/core/presentation/theme/brand_colors.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/sales_import/domain/distribution_schedule.dart';
import 'package:conecta/features/sales_import/domain/sales_import.dart';
import 'package:conecta/features/sales_import/presentation/import_period.dart';
import 'package:flutter/cupertino.dart';

class SalesImportSummaryPage extends StatelessWidget {
  const SalesImportSummaryPage({
    required this.result,
    required this.lineCount,
    required this.onFinished,
    this.now = DateTime.now,
    super.key,
  });

  static const _eligibleColor = CupertinoDynamicColor.withBrightness(
    color: BrandColors.green,
    darkColor: BrandColors.darkAccentGreen,
  );

  final SalesImport result;
  final int lineCount;
  final VoidCallback onFinished;
  final DateTime Function() now;

  @override
  Widget build(BuildContext context) {
    final distribution = brasiliaClock(nextDistribution(result.importedAt));
    final secondary = TextStyle(
      color: ConectaTheme.secondaryTextColor.resolveFrom(context),
      fontSize: 13,
    );

    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground,
      navigationBar: const ConectaNavigationBar(
        automaticallyImplyLeading: false,
        title: 'Importação concluída',
      ),
      child: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                children: [
                  const SizedBox(height: 24),
                  const Icon(
                    CupertinoIcons.check_mark_circled_solid,
                    size: 72,
                    color: BrandColors.green,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Vendas de '
                    '${formatPeriod(result.periodStart, result.periodEnd, now())}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '$lineCount linhas lidas da planilha',
                    textAlign: TextAlign.center,
                    style: secondary.copyWith(fontSize: 15),
                  ),
                  CupertinoListSection.insetGrouped(
                    header: const Text('Abastecimentos'),
                    footer: Text(
                      'Os pontos, a litragem e os descontos conquistados serão '
                      'creditados na segunda-feira, '
                      '${formatListDate(distribution, distribution)}, às '
                      '${formatTime(distribution)}.',
                      style: secondary,
                    ),
                    children: [
                      _CountRow(
                        title: 'Registrados para a próxima distribuição',
                        subtitle: 'Clientes com conta ativa',
                        count: result.eligibleCount,
                        color: _eligibleColor.resolveFrom(context),
                      ),
                      _CountRow(
                        title: 'Registrados sem crédito',
                        subtitle: 'Sem conta ou anteriores à conta',
                        count: result.uncreditedCount,
                      ),
                      _CountRow(
                        title: 'Ignorados',
                        subtitle: 'Sem CPF ou CNPJ, ou já registrados',
                        count: result.ignoredCount,
                      ),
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
                  onPressed: onFinished,
                  child: const Text('Concluir'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CountRow extends StatelessWidget {
  const _CountRow({
    required this.title,
    required this.subtitle,
    required this.count,
    this.color,
  });

  final String title;
  final String subtitle;
  final int count;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return CupertinoListTile(
      title: Text(title, maxLines: 2),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          color: ConectaTheme.secondaryTextColor.resolveFrom(context),
        ),
      ),
      trailing: Text(
        '$count',
        style: TextStyle(
          color: color ?? CupertinoColors.label.resolveFrom(context),
          fontSize: 17,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
