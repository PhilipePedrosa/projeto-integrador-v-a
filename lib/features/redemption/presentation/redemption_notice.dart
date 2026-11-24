import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:flutter/cupertino.dart';

class RedemptionNotice extends StatelessWidget {
  const RedemptionNotice({
    required this.icon,
    required this.title,
    required this.message,
    required this.actions,
    this.topAction,
    this.details = const [],
    this.footer,
    super.key,
  });

  static const _iconBackground = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFE3F1E8),
    darkColor: Color(0xFF1C3326),
  );

  final IconData icon;
  final String title;
  final String message;
  final List<Widget> actions;
  final Widget? topAction;
  final List<Widget> details;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final theme = CupertinoTheme.of(context);

    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: topAction ?? const SizedBox(height: 48),
              ),
              Expanded(
                child: ListView(
                  children: [
                    const SizedBox(height: 32),
                    Center(
                      child: Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          color: _iconBackground.resolveFrom(context),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Icon(icon, size: 40, color: theme.primaryColor),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.navLargeTitleTextStyle.copyWith(
                        fontSize: 28,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: ConectaTheme.secondaryTextColor.resolveFrom(
                          context,
                        ),
                      ),
                    ),
                    if (details.isNotEmpty)
                      CupertinoListSection.insetGrouped(
                        margin: const EdgeInsets.only(top: 24),
                        children: details,
                      ),
                    ?footer,
                  ],
                ),
              ),
              for (final action in actions)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: action,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
