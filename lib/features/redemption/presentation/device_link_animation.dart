import 'package:conecta/core/presentation/theme/brand_colors.dart';
import 'package:flutter/cupertino.dart';

class DeviceLinkAnimation extends StatefulWidget {
  const DeviceLinkAnimation({super.key});

  @override
  State<DeviceLinkAnimation> createState() => _DeviceLinkAnimationState();
}

class _DeviceLinkAnimationState extends State<DeviceLinkAnimation>
    with SingleTickerProviderStateMixin {
  static const _dots = 5;

  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primary = CupertinoTheme.of(context).primaryColor;

    return ExcludeSemantics(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const _Device(icon: CupertinoIcons.drop, color: BrandColors.yellow),
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) => Row(
              children: [
                for (var index = 0; index < _dots; index++)
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: primary.withValues(
                        alpha: (_controller.value * _dots).floor() == index
                            ? 1
                            : 0.35,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          _Device(icon: CupertinoIcons.person, color: primary),
        ],
      ),
    );
  }
}

class _Device extends StatelessWidget {
  const _Device({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      height: 120,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        border: Border.all(
          color: CupertinoColors.label.resolveFrom(context),
          width: 2.5,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(icon, color: color, size: 28),
    );
  }
}
