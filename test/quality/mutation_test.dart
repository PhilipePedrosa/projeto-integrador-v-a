@Tags(['quality', 'mutation'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory report;

  setUp(() => report = Directory.systemTemp.createTempSync('mutation'));
  tearDown(() => report.deleteSync(recursive: true));

  test(
    'the report shows the proportion of mutants the tests did not detect',
    () async {
      const fixture = 'test/quality/fixtures/mutation';

      final result = await Process.run(
        'tool/mutate.sh',
        [],
        environment: {
          'MUTATION_FILES': '$fixture/milestone.dart',
          'MUTATION_TEST_COMMAND': 'flutter test $fixture/milestone_check.dart',
          'MUTATION_REPORT_DIR': report.path,
        },
      );

      expect(result.stdout, contains('Undetected Mutations: 1 (50.00%)'));
      expect(
        File('${report.path}/mutation-test-report.html').existsSync(),
        isTrue,
      );
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
