import 'package:conecta/core/data/local/local_database.dart';
import 'package:conecta/features/access/domain/local_cache.dart';

class DriftLocalCache implements LocalCache {
  const DriftLocalCache(this._database);

  final LocalDatabase _database;

  @override
  Future<void> clear() {
    return _database.transaction(() async {
      await _database.delete(_database.pendingOperations).go();
      await _database.delete(_database.cacheEntries).go();
      await _database.delete(_database.syncStates).go();
    });
  }
}
