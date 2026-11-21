import 'package:conecta/features/sales_import/domain/distribution_schedule.dart';
import 'package:flutter/foundation.dart';

@immutable
class ImportWeek {
  const ImportWeek({required this.start, required this.end});

  factory ImportWeek.before(DateTime reference) {
    final local = brasiliaClock(reference);
    final monday = DateTime(
      local.year,
      local.month,
      local.day - (local.weekday - DateTime.monday),
    );

    return ImportWeek(
      start: DateTime(monday.year, monday.month, monday.day - 7),
      end: DateTime(monday.year, monday.month, monday.day - 1),
    );
  }

  final DateTime start;
  final DateTime end;

  @override
  bool operator ==(Object other) {
    return other is ImportWeek && other.start == start && other.end == end;
  }

  @override
  int get hashCode => Object.hash(start, end);
}
