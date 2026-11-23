import 'package:flutter/foundation.dart';

@immutable
class ReportPeriod {
  const ReportPeriod({required this.start, required this.end});

  factory ReportPeriod.currentMonth(DateTime now) {
    return ReportPeriod(
      start: DateTime(now.year, now.month),
      end: DateTime(now.year, now.month, now.day),
    );
  }

  final DateTime start;
  final DateTime end;

  bool get isValid => !end.isBefore(start);

  ReportPeriod withStart(DateTime start) =>
      ReportPeriod(start: start, end: end);

  ReportPeriod withEnd(DateTime end) => ReportPeriod(start: start, end: end);

  @override
  bool operator ==(Object other) {
    return other is ReportPeriod && other.start == start && other.end == end;
  }

  @override
  int get hashCode => Object.hash(start, end);
}
