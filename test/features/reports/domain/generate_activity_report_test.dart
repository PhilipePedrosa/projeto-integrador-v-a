import 'package:conecta/features/reports/domain/generate_activity_report.dart';
import 'package:conecta/features/reports/domain/report_errors.dart';
import 'package:conecta/features/reports/domain/report_format.dart';
import 'package:conecta/features/reports/domain/report_period.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/reports_fakes.dart';

void main() {
  late FakeReportsRepository repository;
  late FakeActivityReportRenderer renderer;
  late FakeReportSharer sharer;
  late GenerateActivityReport generate;
  final november = ReportPeriod(
    start: DateTime(2026, 11),
    end: DateTime(2026, 11, 30),
  );

  setUp(() {
    repository = FakeReportsRepository();
    renderer = FakeActivityReportRenderer();
    sharer = FakeReportSharer();
    generate = GenerateActivityReport(repository, renderer, sharer);
  });

  test(
    'shares the PDF of the movement of the period (HU36 criterion 1)',
    () async {
      await generate.execute(november, ReportFormat.pdf);

      expect(renderer.rendered.single, (
        november,
        sampleActivity,
        ReportFormat.pdf,
      ));
      expect(
        sharer.files.single.name,
        'movimentacao-01-11-2026-a-30-11-2026.pdf',
      );
      expect(sharer.files.single.mimeType, 'application/pdf');
      expect(sharer.files.single.bytes, [1, 2, 3]);
    },
  );

  test(
    'shares the XLSX of the movement of the period (HU36 criterion 2)',
    () async {
      await generate.execute(november, ReportFormat.xlsx);

      expect(
        sharer.files.single.name,
        'movimentacao-01-11-2026-a-30-11-2026.xlsx',
      );
      expect(
        sharer.files.single.mimeType,
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );
    },
  );

  test('refuses a period that ends before it starts', () async {
    await expectLater(
      generate.execute(
        ReportPeriod(start: DateTime(2026, 11, 30), end: DateTime(2026, 11)),
        ReportFormat.pdf,
      ),
      throwsA(isA<InvalidPeriod>()),
    );
    expect(sharer.files, isEmpty);
  });
}
