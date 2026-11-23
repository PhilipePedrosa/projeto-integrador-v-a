import 'package:conecta/features/customer_account/domain/customer_account.dart';
import 'package:conecta/features/customer_account/domain/profile_changes.dart';

enum SaveOutcome { sent, queued }

abstract interface class ProfileRepository {
  Stream<CustomerAccount?> watch();

  Future<void> synchronize();

  Future<SaveOutcome> save(ProfileChanges changes);

  Future<int> pendingChanges();

  Future<DateTime?> lastSynchronizedAt();
}
