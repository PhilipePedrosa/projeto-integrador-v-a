import 'package:conecta/core/presentation/theme/brand_colors.dart';
import 'package:flutter/cupertino.dart';

const _actionColor = CupertinoDynamicColor.withBrightness(
  color: BrandColors.deepGreen,
  darkColor: BrandColors.darkAccentGreen,
);

const _destructiveColor = CupertinoDynamicColor.withBrightness(
  color: Color(0xFF9E0010),
  darkColor: Color(0xFFFF6961),
);

Future<bool> showConfirmation(
  BuildContext context, {
  required String title,
  required String content,
  required String cancelLabel,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final confirmed = await showCupertinoDialog<bool>(
    context: context,
    builder: (context) => CupertinoTheme(
      data: CupertinoTheme.of(context)
          .copyWith(primaryColor: _actionColor.resolveFrom(context)),
      child: CupertinoAlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(cancelLabel),
          ),
          CupertinoDialogAction(
            isDefaultAction: !destructive,
            isDestructiveAction: destructive,
            textStyle: destructive
                ? TextStyle(color: _destructiveColor.resolveFrom(context))
                : null,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    ),
  );

  return confirmed ?? false;
}
