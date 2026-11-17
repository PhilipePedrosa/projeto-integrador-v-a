import 'package:conecta/core/presentation/theme/brand_colors.dart';
import 'package:flutter/cupertino.dart';

class RedemptionWaves extends StatefulWidget {
  const RedemptionWaves({super.key});

  @override
  State<RedemptionWaves> createState() => _RedemptionWavesState();
}

class _RedemptionWavesState extends State<RedemptionWaves>
    with SingleTickerProviderStateMixin {
  static const _size = 260.0;
  static const _core = 160.0;

  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: _size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (final delay in [0.0, 0.5])
            AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                final progress = (_controller.value + delay) % 1;

                return Container(
                  width: _core + (_size - _core) * progress,
                  height: _core + (_size - _core) * progress,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: BrandColors.green.withValues(
                      alpha: 0.25 * (1 - progress),
                    ),
                  ),
                );
              },
            ),
          Container(
            width: _core,
            height: _core,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: BrandColors.green,
            ),
            child: const Icon(
              CupertinoIcons.dot_radiowaves_left_right,
              size: 44,
              color: CupertinoColors.white,
              semanticLabel: 'Aparelho visível',
            ),
          ),
        ],
      ),
    );
  }
}
