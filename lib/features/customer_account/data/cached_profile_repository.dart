import 'dart:convert';

import 'package:conecta/core/data/local/local_database.dart';
import 'package:conecta/core/data/synchronizer.dart';
import 'package:conecta/features/customer_account/data/profile_local_data_source.dart';
import 'package:conecta/features/customer_account/data/profile_remote_data_source.dart';
import 'package:conecta/features/customer_account/domain/customer_account.dart';
import 'package:conecta/features/customer_account/domain/profile_changes.dart';
import 'package:conecta/features/customer_account/domain/profile_repository.dart';
import 'package:conecta/features/customer_account/domain/registration_errors.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CachedProfileRepository implements ProfileRepository {
  const CachedProfileRepository(this._remote, this._local, this._synchronizer);

  static const _tables = [
    ProfileLocalDataSource.usersTable,
    ProfileLocalDataSource.profilesTable,
  ];

  final ProfileRemote _remote;
  final ProfileLocalDataSource _local;
  final Synchronizer _synchronizer;

  @override
  Stream<CustomerAccount?> watch() {
    return _local.watch().map((model) => model?.toEntity());
  }

  @override
  Future<void> synchronize() async {
    for (final operation in await _local.pending()) {
      await _send(operation);
    }

    for (final table in _tables) {
      await _synchronizer.sync(table, _remote);
    }
  }

  Future<void> _send(PendingOperation operation) async {
    try {
      await _remote.updateProfile(
        jsonDecode(operation.data) as Map<String, Object?>,
      );
      await _local.remove(operation.id);
    } on EmailAlreadyInUse {
      await _discard(operation);
    } on PostgrestException {
      await _discard(operation);
    } on Exception {
      await _local.recordAttempt(operation);
      rethrow;
    }
  }

  Future<void> _discard(PendingOperation operation) async {
    await _local.remove(operation.id);
    await _local.discardLocalChanges();
  }

  @override
  Future<SaveOutcome> save(ProfileChanges changes) async {
    final params = _params(changes);

    try {
      await _remote.updateProfile(params);
    } on EmailAlreadyInUse {
      rethrow;
    } on PostgrestException {
      rethrow;
    } on Exception {
      await _local.enqueue(params);
      await _local.applyLocally(params);

      return SaveOutcome.queued;
    }

    await _synchronizer.sync(ProfileLocalDataSource.profilesTable, _remote);

    return SaveOutcome.sent;
  }

  @override
  Future<int> pendingChanges() => _local.count();

  @override
  Future<DateTime?> lastSynchronizedAt() {
    return _synchronizer.checkedAt(ProfileLocalDataSource.profilesTable);
  }

  static Map<String, Object?> _params(ProfileChanges changes) {
    final address = changes.address;

    return {
      'p_name': changes.name,
      'p_last_name': changes.lastName,
      'p_phone': changes.phone,
      'p_email': changes.email,
      'p_postal_code': address.postalCode,
      'p_street': address.street,
      'p_district': address.district,
      'p_city': address.city,
      'p_state': address.state,
    };
  }
}
