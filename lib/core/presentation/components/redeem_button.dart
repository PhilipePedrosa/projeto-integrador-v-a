import 'package:conecta/core/presentation/theme/brand_colors.dart';
import 'package:flutter/cupertino.dart';

class RedeemButton extends StatelessWidget {
  const RedeemButton({required this.onPressed, super.key});

  static const _textColor = Color(0xFF3A2E05);

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      color: BrandColors.yellow,
      borderRadius: BorderRadius.circular(28),
      minimumSize: const Size.fromHeight(52),
      onPressed: onPressed,
      child: const Text(
        'Resgatar pontos',
        style: TextStyle(color: _textColor, fontWeight: FontWeight.w600),
      ),
    );
  }
}
