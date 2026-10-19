@Tags(['quality', 'coupling'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Future<ProcessResult> runLakos(String root, {String? metricsFile}) {
  return Process.run('dart', [
    'run',
    'lakos',
    '--no-tree',
    '--metrics',
    '--no-cycles-allowed',
    if (metricsFile != null) ...['--format', 'json', '--output', metricsFile],
    root,
  ]);
}

void main() {
  group('cycle detection', () {
    late Directory project;

    setUp(() {
      project = Directory.systemTemp.createTempSync('coupling');
      Directory('${project.path}/lib').createSync();
      File('${project.path}/pubspec.yaml').writeAsStringSync('name: fixture\n');
      File('${project.path}/lib/a.dart')
          .writeAsStringSync("import 'b.dart';\n");
    });

    tearDown(() => project.deleteSync(recursive: true));

    test('fails when two files depend on each other', () async {
      File('${project.path}/lib/b.dart')
          .writeAsStringSync("import 'a.dart';\n");

      final result = await runLakos('${project.path}/lib');

      expect(result.exitCode, isNot(0));
    });

    test('passes when the dependencies have no cycle', () async {
      File('${project.path}/lib/b.dart').writeAsStringSync('const b = 1;\n');

      final result = await runLakos('${project.path}/lib');

      expect(result.exitCode, 0);
    });
  });

  test('lib has no dependency cycle and its metrics are saved', () async {
    Directory('build').createSync(recursive: true);

    final result = await runLakos('lib', metricsFile: 'build/lakos.json');
    final graph = jsonDecode(
      File('build/lakos.json').readAsStringSync(),
    ) as Map<String, Object?>;
    final metrics = graph['metrics']! as Map<String, Object?>;

    expect(result.exitCode, 0, reason: '${result.stdout}${result.stderr}');
    expect(metrics['isAcyclic'], isTrue);
  });
}
