import 'package:conecta/core/presentation/components/large_title_scaffold.dart';
import 'package:conecta/core/presentation/components/redeem_button.dart';
import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/core/presentation/theme/brand_colors.dart';
import 'package:conecta/features/sales_import/domain/import_week.dart';
import 'package:conecta/features/sales_import/presentation/admin_home_cubit.dart';
import 'package:conecta/features/sales_import/presentation/admin_home_state.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AdminHomePage extends StatelessWidget {
  const AdminHomePage({
    required this.onOpenSalesImport,
    required this.onOpenRedemptionsByOperator,
    required this.onOpenActivityReport,
    required this.onRedeem,
    super.key,
  });

  static const _rowPadding = EdgeInsetsDirectional.fromSTEB(20, 12, 14, 12);

  final VoidCallback onOpenSalesImport;
  final VoidCallback onOpenRedemptionsByOperator;
  final VoidCallback onOpenActivityReport;
  final VoidCallback onRedeem;

  @override
  Widget build(BuildContext context) {
    return LargeTitleScaffold(
      title: 'Início',
      backgroundColor: CupertinoColors.systemGroupedBackground,
      builder: (context, scrollController, largeTitle) =>
          BlocBuilder<AdminHomeCubit, AdminHomeState>(
            builder: (context, state) => CustomScrollView(
              controller: scrollController,
              slivers: [
                largeTitle,
                if (state.missingWeek case final week?)
                  SliverToBoxAdapter(
                    child: _ImportWarning(
                      week: week,
                      onImport: onOpenSalesImport,
                    ),
                  ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: RedeemButton(onPressed: onRedeem),
                  ),
                ),
                SliverToBoxAdapter(
                  child: CupertinoListSection.insetGrouped(
                    header: const Text('Gestão'),
                    children: [
                      CupertinoListTile(
                        padding: _rowPadding,
                        leading: const Icon(CupertinoIcons.tray_arrow_down),
                        title: const Text('Importação de vendas'),
                        trailing: const CupertinoListTileChevron(),
                        onTap: onOpenSalesImport,
                      ),
                      CupertinoListTile(
                        padding: _rowPadding,
                        leading: const Icon(CupertinoIcons.person_2),
                        title: const Text('Resgates por operador'),
                        trailing: const CupertinoListTileChevron(),
                        onTap: onOpenRedemptionsByOperator,
                      ),
                      CupertinoListTile(
                        padding: _rowPadding,
                        leading: const Icon(CupertinoIcons.doc_text),
                        title: const Text('Relatório de movimentação'),
                        trailing: const CupertinoListTileChevron(),
                        onTap: onOpenActivityReport,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
    );
  }
}

class _ImportWarning extends StatelessWidget {
  const _ImportWarning({required this.week, required this.onImport});

  static const _background = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFFFF3C4),
    darkColor: Color(0xFF3A2E05),
  );
  static const _text = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF3A2E05),
    darkColor: Color(0xFFFFF3C4),
  );
  static const _button = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF3A2E05),
    darkColor: BrandColors.yellow,
  );
  static const _buttonText = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFFFF3C4),
    darkColor: Color(0xFF3A2E05),
  );

  final ImportWeek week;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    final text = _text.resolveFrom(context);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _background.resolveFrom(context),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(CupertinoIcons.bell, color: text),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Importação pendente',
                      style: TextStyle(
                        color: text,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Não há vendas importadas da semana de '
                      '${formatDayMonth(week.start)} a '
                      '${formatDayMonth(week.end)}.',
                      style: TextStyle(color: text),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          CupertinoButton(
            color: _button.resolveFrom(context),
            borderRadius: BorderRadius.circular(24),
            minimumSize: const Size.square(48),
            onPressed: onImport,
            child: Text(
              'Importar agora',
              style: TextStyle(
                color: _buttonText.resolveFrom(context),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
