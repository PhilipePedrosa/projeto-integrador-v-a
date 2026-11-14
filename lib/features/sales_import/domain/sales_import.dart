class SalesImport {
  const SalesImport({
    required this.fileName,
    required this.periodStart,
    required this.periodEnd,
    required this.eligibleCount,
    required this.uncreditedCount,
    required this.ignoredCount,
    required this.importedAt,
  });

  final String fileName;
  final DateTime periodStart;
  final DateTime periodEnd;
  final int eligibleCount;
  final int uncreditedCount;
  final int ignoredCount;
  final DateTime importedAt;
}
