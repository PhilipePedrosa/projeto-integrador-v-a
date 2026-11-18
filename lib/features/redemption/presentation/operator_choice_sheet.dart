import 'package:conecta/core/presentation/components/initials_avatar.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:flutter/cupertino.dart';

class OperatorChoiceSheet extends StatelessWidget {
  const OperatorChoiceSheet({
    required this.currentName,
    required this.onContinue,
    required this.onOther,
    required this.onCancel,
    super.key,
  });

  static const _rowPadding = EdgeInsetsDirectional.fromSTEB(16, 12, 14, 12);

  final String currentName;
  final VoidCallback onContinue;
  final VoidCallback onOther;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final secondary = ConectaTheme.secondaryTextColor.resolveFrom(context);

    return SafeArea(
      child: Container(
        margin: const EdgeInsets.all(8),
        padding: const EdgeInsets.fromLTRB(8, 20, 8, 8),
        decoration: BoxDecoration(
          color: CupertinoColors.systemGroupedBackground.resolveFrom(context),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Quem está fazendo o resgate?',
              textAlign: TextAlign.center,
              style: CupertinoTheme.of(context).textTheme.navTitleTextStyle,
            ),
            const SizedBox(height: 4),
            Text(
              'O resgate fica em nome do operador escolhido.',
              textAlign: TextAlign.center,
              style: TextStyle(color: secondary, fontSize: 13),
            ),
            CupertinoListSection.insetGrouped(
              margin: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
              children: [
                CupertinoListTile(
                  padding: _rowPadding,
                  leading: InitialsAvatar(currentName),
                  leadingSize: 40,
                  title: Text('Continuar como $currentName'),
                  subtitle: Text(
                    'Usuário conectado',
                    style: TextStyle(color: secondary),
                  ),
                  trailing: const CupertinoListTileChevron(),
                  onTap: onContinue,
                ),
                CupertinoListTile(
                  padding: _rowPadding,
                  leading: const Icon(CupertinoIcons.person_2),
                  leadingSize: 40,
                  title: const Text('Outro operador'),
                  trailing: const CupertinoListTileChevron(),
                  onTap: onOther,
                ),
              ],
            ),
            CupertinoButton.tinted(
              onPressed: onCancel,
              child: const Text('Cancelar'),
            ),
          ],
        ),
      ),
    );
  }
}
