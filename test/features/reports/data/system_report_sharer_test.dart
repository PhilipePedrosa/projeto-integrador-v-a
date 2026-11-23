import 'dart:io';

import 'package:conecta/features/reports/data/system_report_sharer.dart';
import 'package:conecta/features/reports/domain/report_file.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:share_plus/share_plus.dart';

class MockSharePlus extends Mock implements SharePlus {}

class FakeShareParams extends Fake implements ShareParams {}

void main() {
  setUpAll(() => registerFallbackValue(FakeShareParams()));

  test('opens the share sheet of the system with the file (HU36 criterion '
      '1)', () async {
    final directory = await Directory.systemTemp.createTemp('reports');
    addTearDown(() => directory.delete(recursive: true));
    final share = MockSharePlus();
    when(
      () => share.share(any()),
    ).thenAnswer((_) async => const ShareResult('', ShareResultStatus.success));

    await SystemReportSharer(share, () async => directory).share(
      const ReportFile(
        name: 'movimentacao.pdf',
        mimeType: 'application/pdf',
        bytes: [37, 80, 68, 70],
      ),
    );

    final params =
        verify(() => share.share(captureAny())).captured.single as ShareParams;
    final file = params.files!.single;

    expect(file.path, '${directory.path}/movimentacao.pdf');
    expect(file.mimeType, 'application/pdf');
    expect(await File(file.path).readAsBytes(), [37, 80, 68, 70]);
  });
}
