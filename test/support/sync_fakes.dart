import 'package:conecta/core/data/remote_changes.dart';

class FakeRemoteChanges implements RemoteChanges {
  FakeRemoteChanges(this.rows);

  static const _maxRequests = 10;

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

    if (requests.length > _maxRequests) {
      throw StateError('The synchronization does not reach the last page.');
    }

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

class FakeTablesRemote implements RemoteChanges {
  final tables = <String, List<Map<String, Object?>>>{};
  final requests = <(String, DateTime?)>[];
  bool offline = false;

  @override
  Future<List<Map<String, Object?>>> changedSince(
    String table,
    DateTime? since, {
    required int offset,
    required int limit,
  }) async {
    if (offline) {
      throw Exception('offline');
    }

    requests.add((table, since?.toUtc()));

    final changed = [
      for (final row in tables[table] ?? const <Map<String, Object?>>[])
        if (since == null ||
            DateTime.parse(row['updated_at']! as String).isAfter(since))
          row,
    ];

    return changed.skip(offset).take(limit).toList();
  }
}
