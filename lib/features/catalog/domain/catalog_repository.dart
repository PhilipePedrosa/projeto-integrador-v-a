import 'package:conecta/core/domain/fuel.dart';

abstract interface class CatalogRepository {
  Stream<List<Fuel>> fuels();
}
