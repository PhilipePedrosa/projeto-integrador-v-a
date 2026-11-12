import 'package:conecta/core/presentation/formats.dart';

String formatPeriod(DateTime start, DateTime end, DateTime now) {
  return '${formatListDate(start.toLocal(), now)} a '
      '${formatListDate(end.toLocal(), now)}';
}
