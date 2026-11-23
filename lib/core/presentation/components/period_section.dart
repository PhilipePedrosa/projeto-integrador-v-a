import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:flutter/cupertino.dart';

class PeriodSection extends StatelessWidget {
  const PeriodSection({
    required this.start,
    required this.end,
    required this.onStart,
    required this.onEnd,
    super.key,
  });

  final DateTime start;
  final DateTime end;
  final ValueChanged<DateTime> onStart;
  final ValueChanged<DateTime> onEnd;

  @override
  Widget build(BuildContext context) {
    return CupertinoListSection.insetGrouped(
      header: const Text('Período'),
      children: [
        _DateRow(label: 'De', date: start, onChanged: onStart),
        _DateRow(label: 'Até', date: end, onChanged: onEnd),
      ],
    );
  }
}

class _DateRow extends StatelessWidget {
  const _DateRow({
    required this.label,
    required this.date,
    required this.onChanged,
  });

  final String label;
  final DateTime date;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    return CupertinoListTile(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 12),
      title: Text(label),
      additionalInfo: Text(
        formatDate(date),
        style: TextStyle(
          color: ConectaTheme.secondaryTextColor.resolveFrom(context),
        ),
      ),
      onTap: () => _pick(context),
    );
  }

  Future<void> _pick(BuildContext context) async {
    var chosen = date;

    await showCupertinoModalPopup<void>(
      context: context,
      builder: (context) => Container(
        height: 280,
        color: CupertinoColors.systemBackground.resolveFrom(context),
        child: SafeArea(
          top: false,
          child: CupertinoDatePicker(
            mode: CupertinoDatePickerMode.date,
            initialDateTime: date,
            onDateTimeChanged: (value) => chosen = value,
          ),
        ),
      ),
    );

    final day = DateTime(chosen.year, chosen.month, chosen.day);

    if (day != date) {
      onChanged(day);
    }
  }
}
