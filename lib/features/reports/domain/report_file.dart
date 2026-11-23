import 'package:flutter/foundation.dart';

@immutable
class ReportFile {
  const ReportFile({
    required this.name,
    required this.mimeType,
    required this.bytes,
  });

  final String name;
  final String mimeType;
  final List<int> bytes;
}
