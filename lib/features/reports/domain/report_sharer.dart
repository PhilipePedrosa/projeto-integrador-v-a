import 'package:conecta/features/reports/domain/report_file.dart';

abstract interface class ReportSharer {
  Future<void> share(ReportFile file);
}
