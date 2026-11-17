import 'package:conecta/features/sales_import/domain/check_weekly_import.dart';
import 'package:conecta/features/sales_import/domain/import_week.dart';
import 'package:conecta/features/sales_import/presentation/admin_home_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AdminHomeCubit extends Cubit<AdminHomeState> {
  AdminHomeCubit({required this._checkWeeklyImport, this._now = DateTime.now})
    : super(const AdminHomeState());

  final CheckWeeklyImport _checkWeeklyImport;
  final DateTime Function() _now;

  Future<void> load() async {
    final ImportWeek? missingWeek;

    try {
      missingWeek = await _checkWeeklyImport.execute(_now());
    } on Exception {
      return;
    }

    emit(AdminHomeState(missingWeek: missingWeek));
  }
}
