import 'package:conecta/core/domain/session.dart';
import 'package:conecta/features/access/domain/stored_login.dart';

typedef SignedInCallback = void Function(Session session, StoredLogin? login);
