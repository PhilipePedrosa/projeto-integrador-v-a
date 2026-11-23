import 'dart:io';

import 'package:conecta/features/reports/domain/report_file.dart';
import 'package:conecta/features/reports/domain/report_sharer.dart';
import 'package:share_plus/share_plus.dart';

class SystemReportSharer implements ReportSharer {
  const SystemReportSharer(this._share, this._temporaryDirectory);

  final SharePlus _share;
  final Future<Directory> Function() _temporaryDirectory;

  @override
  Future<void> share(ReportFile file) async {
    final directory = await _temporaryDirectory();
    final saved = File('${directory.path}/${file.name}');

    await saved.writeAsBytes(file.bytes, flush: true);
    await _share.share(
      ShareParams(files: [XFile(saved.path, mimeType: file.mimeType)]),
    );
  }
}
