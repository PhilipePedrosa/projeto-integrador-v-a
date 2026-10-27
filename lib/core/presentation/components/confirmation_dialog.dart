import 'package:conecta/core/presentation/theme/brand_colors.dart';
import 'package:flutter/cupertino.dart';

const _actionColor = CupertinoDynamicColor.withBrightness(
  color: BrandColors.deepGreen,
  darkColor: BrandColors.darkAccentGreen,
);

Future<bool> showConfirmation(
  BuildContext context, {
  required String title,
  required String content,
  required String cancelLabel,
  required String confirmLabel,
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
            isDefaultAction: true,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    ),
  );

  return confirmed ?? false;
}
