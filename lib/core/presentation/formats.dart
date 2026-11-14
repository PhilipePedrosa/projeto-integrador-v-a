import 'package:decimal/decimal.dart';

final _decimalInput = RegExp(r'^\d+([.,]\d{1,2})?$');

String formatMoney(Decimal value) => 'R\$ ${formatDecimal(value)}';

String formatDecimal(Decimal value) {
  final [whole, cents] = value.toStringAsFixed(2).split('.');
  final grouped = whole.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+$)'),
    (_) => '.',
  );

  return '$grouped,$cents';
}

Decimal? parseDecimal(String text) {
  final trimmed = text.trim();

  return _decimalInput.hasMatch(trimmed)
      ? Decimal.parse(trimmed.replaceAll(',', '.'))
      : null;
}

String formatTime(DateTime time) {
  final minutes = time.minute.toString().padLeft(2, '0');

  return time.minute == 0 ? '${time.hour}h' : '${time.hour}h$minutes';
}

String formatDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');

  return '$day/$month/${date.year}';
}

String formatDateTime(DateTime time) {
  return '${formatDate(time)} às ${formatTime(time)}';
}

String formatListDate(DateTime date, DateTime now) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');

  return date.year == now.year ? '$day/$month' : '$day/$month/${date.year}';
}
