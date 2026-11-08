import 'package:conecta/core/data/remote_changes.dart';

class FakeRemoteChanges implements RemoteChanges {
  FakeRemoteChanges(this.rows);

  List<Map<String, Object?>> rows;
  final requests = <(String, DateTime?, int, int)>[];

  @override
  Future<List<Map<String, Object?>>> changedSince(
    String table,
    DateTime? since, {
    required int offset,
    required int limit,
  }) async {
    requests.add((table, since, offset, limit));

    final changed = [
      for (final row in rows)
        if (since == null ||
            DateTime.parse(row['updated_at']! as String).isAfter(since))
          row,
    ];

    return changed.skip(offset).take(limit).toList();
  }
}

class FailingRemoteChanges implements RemoteChanges {
  @override
  Future<List<Map<String, Object?>>> changedSince(
    String table,
    DateTime? since, {
    required int offset,
    required int limit,
  }) async {
    throw Exception('offline');
  }
}
