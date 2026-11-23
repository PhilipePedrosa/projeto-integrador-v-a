import 'package:conecta/features/reports/domain/activity_report_renderer.dart';
import 'package:conecta/features/reports/domain/report_errors.dart';
import 'package:conecta/features/reports/domain/report_file.dart';
import 'package:conecta/features/reports/domain/report_format.dart';
import 'package:conecta/features/reports/domain/report_period.dart';
import 'package:conecta/features/reports/domain/report_sharer.dart';
import 'package:conecta/features/reports/domain/reports_repository.dart';

class GenerateActivityReport {
  const GenerateActivityReport(this._repository, this._renderer, this._sharer);

  final ReportsRepository _repository;
  final ActivityReportRenderer _renderer;
  final ReportSharer _sharer;

  Future<void> execute(ReportPeriod period, ReportFormat format) async {
    if (!period.isValid) {
      throw const InvalidPeriod();
    }

    final entries = await _repository.activity(period);

    await _sharer.share(
      ReportFile(
        name:
            'movimentacao-${_date(period.start)}-a-${_date(period.end)}.'
            '${format.extension}',
        mimeType: format.mimeType,
        bytes: await _renderer.render(period, entries, format),
      ),
    );
  }

  static String _date(DateTime date) {
    String twoDigits(int value) => value.toString().padLeft(2, '0');

    return '${twoDigits(date.day)}-${twoDigits(date.month)}-${date.year}';
  }
}
