import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/redemption/presentation/redemption_notice.dart';
import 'package:flutter/cupertino.dart';

class RedemptionTutorial extends StatefulWidget {
  const RedemptionTutorial({required this.onFinished, super.key});

  final VoidCallback onFinished;

  @override
  State<RedemptionTutorial> createState() => _RedemptionTutorialState();
}

class _RedemptionTutorialState extends State<RedemptionTutorial> {
  static const _pages = [
    (
      icon: CupertinoIcons.dot_radiowaves_left_right,
      title: 'Resgate por proximidade',
      message:
          'Para resgatar pontos, o seu aparelho e o do frentista conversam '
          'por Bluetooth quando estão perto um do outro.',
    ),
    (
      icon: CupertinoIcons.device_phone_portrait,
      title: 'As duas telas abertas',
      message:
          'O cliente abre Resgatar pontos, e o frentista procura os clientes '
          'por perto. Os dois aparelhos ficam nessas telas até o fim.',
    ),
    (
      icon: CupertinoIcons.lock_shield,
      title: 'Confirmação com biometria',
      message:
          'O resgate só é concluído quando o cliente o confirma no próprio '
          'aparelho com a biometria. Nada é debitado sem essa confirmação.',
    ),
  ];

  var _page = 0;

  void _continue() {
    if (_page == _pages.length - 1) {
      widget.onFinished();
    } else {
      setState(() => _page++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final page = _pages[_page];

    return RedemptionNotice(
      icon: page.icon,
      title: page.title,
      message: page.message,
      topAction: CupertinoButton(
        minimumSize: const Size.square(48),
        onPressed: widget.onFinished,
        child: const Text('Pular'),
      ),
      footer: _PageDots(count: _pages.length, current: _page),
      actions: [
        CupertinoButton.filled(
          onPressed: _continue,
          child: const Text('Continuar'),
        ),
      ],
    );
  }
}

class _PageDots extends StatelessWidget {
  const _PageDots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Página ${current + 1} de $count',
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.only(top: 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var index = 0; index < count; index++)
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: index == current
                        ? CupertinoTheme.of(context).primaryColor
                        : ConectaTheme.inactiveTabColor.resolveFrom(context),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
