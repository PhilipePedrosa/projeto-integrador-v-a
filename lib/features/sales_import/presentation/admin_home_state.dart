import 'package:conecta/features/sales_import/domain/import_week.dart';
import 'package:flutter/foundation.dart';

@immutable
class AdminHomeState {
  const AdminHomeState({this.missingWeek});

  final ImportWeek? missingWeek;
}
