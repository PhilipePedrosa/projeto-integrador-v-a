import 'package:conecta/features/access/domain/auth_repository.dart';
import 'package:conecta/features/access/domain/local_cache.dart';

class SignOut {
  const SignOut(this._repository, this._cache);

  final AuthRepository _repository;
  final LocalCache _cache;

  Future<void> execute() async {
    await _repository.signOut();
    await _cache.clear();
  }
}
