import 'package:decimal/decimal.dart';

String formatMoney(Decimal value) {
  final [whole, cents] = value.toStringAsFixed(2).split('.');
  final grouped = whole.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+$)'),
    (_) => '.',
  );

  return 'R\$ $grouped,$cents';
}

String formatTime(DateTime time) {
  final minutes = time.minute.toString().padLeft(2, '0');

  return time.minute == 0 ? '${time.hour}h' : '${time.hour}h$minutes';
}

String formatDateTime(DateTime time) {
  final day = time.day.toString().padLeft(2, '0');
  final month = time.month.toString().padLeft(2, '0');

  return '$day/$month/${time.year} às ${formatTime(time)}';
}
