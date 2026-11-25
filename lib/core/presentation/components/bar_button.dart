import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

class BarButton extends StatelessWidget {
  const BarButton.text(
    this.label, {
    required this.onPressed,
    this.destructive = false,
    super.key,
  }) : icon = null;

  const BarButton.icon(
    IconData this.icon, {
    required this.label,
    required this.onPressed,
    super.key,
  }) : destructive = false;

  static const size = 48.0;
  static const _fontSize = 17.0;
  static const _textPadding = 14.0;
  static const _stretch = 0.15;

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = switch ((onPressed, destructive)) {
      (null, _) => CupertinoColors.inactiveGray.resolveFrom(context),
      (_, true) => ConectaTheme.errorColor.resolveFrom(context),
      _ => CupertinoTheme.of(context).primaryColor,
    };

    if (icon case final icon?) {
      return GlassButton(
        icon: Icon(icon),
        label: label,
        onTap: onPressed ?? () {},
        enabled: onPressed != null,
        width: size,
        height: size,
        iconColor: color,
        stretch: _stretch,
      );
    }

    return GlassButton.custom(
      label: label,
      onTap: onPressed ?? () {},
      enabled: onPressed != null,
      height: size,
      shape: const LiquidRoundedSuperellipse(borderRadius: size / 2),
      stretch: _stretch,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _textPadding),
        child: ExcludeSemantics(
          child: Text(
            label,
            style: TextStyle(fontSize: _fontSize, color: color),
          ),
        ),
      ),
    );
  }
}
