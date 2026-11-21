import 'package:conecta/features/redemption/presentation/redemption_notice.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';

bool get _isIos => defaultTargetPlatform == TargetPlatform.iOS;

class PermissionRequestView extends StatelessWidget {
  const PermissionRequestView({
    required this.onContinue,
    required this.onCancel,
    super.key,
  });

  final VoidCallback onContinue;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final device = _isIos ? 'O iPhone' : 'O aparelho';

    return RedemptionNotice(
      icon: CupertinoIcons.dot_radiowaves_left_right,
      title: 'Encontre o posto por perto',
      message:
          'Para o resgate, o Conecta precisa usar o Bluetooth. $device vai '
          'pedir a sua permissão em seguida.',
      details: const [
        CupertinoListTile(
          padding: EdgeInsetsDirectional.fromSTEB(20, 12, 20, 12),
          leading: Icon(CupertinoIcons.bluetooth),
          title: Text(
            'Bluetooth, para achar os aparelhos por perto',
            maxLines: 2,
          ),
        ),
      ],
      actions: [
        CupertinoButton.filled(
          onPressed: onContinue,
          child: const Text('Continuar'),
        ),
        CupertinoButton.tinted(
          onPressed: onCancel,
          child: const Text('Agora não'),
        ),
      ],
    );
  }
}

class PermissionDeniedView extends StatelessWidget {
  const PermissionDeniedView({
    required this.onOpenSettings,
    required this.onClose,
    super.key,
  });

  final VoidCallback onOpenSettings;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final steps = _isIos
        ? const [
            'Abra os Ajustes do iPhone',
            'Toque em Conecta',
            'Ative o Bluetooth',
          ]
        : const [
            'Abra os Ajustes do aparelho',
            'Toque em Permissões',
            'Permita os Dispositivos próximos',
          ];
    final primary = CupertinoTheme.of(context).primaryColor;

    return RedemptionNotice(
      icon: CupertinoIcons.bluetooth,
      title: 'Permita o Bluetooth',
      message:
          'O resgate só acontece quando os dois aparelhos estão perto um do '
          'outro. O Bluetooth garante essa proximidade e protege a sua '
          'carteira.',
      topAction: CupertinoButton(
        minimumSize: const Size.square(48),
        onPressed: onClose,
        child: const Text('Fechar'),
      ),
      details: [
        for (final (index, step) in steps.indexed)
          CupertinoListTile(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 12),
            leading: Text(
              '${index + 1}',
              style: TextStyle(color: primary, fontWeight: FontWeight.w600),
            ),
            title: Text(
              step,
              style: TextStyle(
                color: CupertinoColors.label.resolveFrom(context),
              ),
            ),
          ),
      ],
      footer: const SizedBox(height: 16),
      actions: [
        CupertinoButton.filled(
          onPressed: onOpenSettings,
          child: const Text('Abrir Ajustes'),
        ),
      ],
    );
  }
}
