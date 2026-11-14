import 'package:flutter/cupertino.dart';

class AdminHomePage extends StatelessWidget {
  const AdminHomePage({required this.onOpenSalesImport, super.key});

  static const _rowPadding = EdgeInsetsDirectional.fromSTEB(20, 12, 14, 12);

  final VoidCallback onOpenSalesImport;

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      child: CustomScrollView(
        slivers: [
          const CupertinoSliverNavigationBar(largeTitle: Text('Início')),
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}
