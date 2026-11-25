import 'package:conecta/core/presentation/theme/brand_colors.dart';
import 'package:conecta/features/redemption/domain/pairing_stage.dart';
import 'package:flutter/cupertino.dart';

class PairingLabel extends StatelessWidget {
  const PairingLabel({required this.stage, required this.text, super.key});

  static const _iconSize = 22.0;

  final PairingStage stage;
  final String text;

  @override
  Widget build(BuildContext context) {
    final green = CupertinoTheme.of(context).primaryColor;
    final gray = CupertinoColors.systemGrey3.resolveFrom(context);
    final (left, right) = switch (stage) {
      PairingStage.searching => (BrandColors.yellow, gray),
      PairingStage.pairing => (BrandColors.yellow, BrandColors.yellow),
      PairingStage.paired => (green, green),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: CupertinoColors.secondarySystemGroupedBackground.resolveFrom(
          context,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Icon(CupertinoIcons.person, size: _iconSize, color: left),
          ),
          ExcludeSemantics(
            child: Icon(CupertinoIcons.person, size: _iconSize, color: right),
          ),
          const SizedBox(width: 8),
          Flexible(child: Text(text, style: const TextStyle(fontSize: 14))),
        ],
      ),
    );
  }
}
