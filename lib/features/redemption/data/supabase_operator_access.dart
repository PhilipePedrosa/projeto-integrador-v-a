import 'package:conecta/features/access/domain/station_network_verifier.dart';
import 'package:conecta/features/redemption/domain/operator_access.dart';
import 'package:conecta/features/redemption/domain/operator_access_errors.dart';
import 'package:conecta/features/redemption/domain/redemption_operator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseOperatorAccess implements OperatorAccess {
  const SupabaseOperatorAccess(this._client, this._stationNetwork);

  static const _unauthorized = 401;
  static const _locked = 423;
  static const _operatorRoles = {2, 3};

  final SupabaseClient _client;
  final StationNetworkVerifier _stationNetwork;

  @override
  Future<List<RedemptionOperator>> activeOperators() async {
    final rows = await _client.rest.rpc<List<dynamic>>('redemption_operators');

    return [
      for (final row in rows.cast<Map<String, Object?>>())
        RedemptionOperator(
          id: row['id']! as String,
          username: row['username']! as String,
          name: row['name']! as String,
        ),
    ];
  }

  @override
  Future<RedemptionOperator> authenticate(
    RedemptionOperator operator,
    String password,
  ) async {
    final proof = await _stationNetwork.getProof();

    try {
      final response = await _client.functions.invoke(
        'authenticate',
        body: {
          'identifier': operator.username,
          'password': password,
          if (proof != null)
            'proof': {'nonce': proof.nonce, 'signature': proof.signature},
        },
      );
      final data = response.data as Map<String, Object?>;

      if (!_operatorRoles.contains(data['role'])) {
        throw const OperatorRefused();
      }

      return operator.withAccessToken(data['access_token']! as String);
    } on FunctionException catch (error) {
      throw switch (error.status) {
        _unauthorized => const WrongOperatorPassword(),
        _locked => OperatorLocked(
          DateTime.parse(
            (error.details as Map<String, Object?>)['locked_until']! as String,
          ),
        ),
        _ => const OperatorRefused(),
      };
    }
  }

  @override
  Future<void> release(RedemptionOperator operator) {
    return _client.auth.admin.signOut(
      operator.accessToken!,
      scope: SignOutScope.local,
    );
  }
}
