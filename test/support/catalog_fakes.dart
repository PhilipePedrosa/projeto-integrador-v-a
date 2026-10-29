import 'dart:async';

import 'package:conecta/core/domain/fuel.dart';
import 'package:conecta/features/catalog/domain/catalog_repository.dart';
import 'package:conecta/features/catalog/domain/fuel_draft.dart';
import 'package:decimal/decimal.dart';

Fuel fuel(
  String name,
  String price, {
  String points = '1.00',
  DateTime? updatedAt,
}) {
  return Fuel(
    id: 'id-$name',
    name: name,
    pricePerLiter: Decimal.parse(price),
    pointsPerLiter: Decimal.parse(points),
    updatedAt: updatedAt ?? DateTime(2026, 10, 27, 9, 10),
  );
}

class FakeCatalogRepository implements CatalogRepository {
  FakeCatalogRepository([this._latest = const []]);

  final _changes = StreamController<List<Fuel>>.broadcast();
  List<Fuel> _latest;
  final savedFuels = <FuelDraft>[];
  final deletedFuels = <String>[];
  Exception? failure;

  void publish(List<Fuel> fuels) {
    _latest = fuels;
    _changes.add(fuels);
  }

  @override
  Stream<List<Fuel>> fuels() async* {
    yield _latest;
    yield* _changes.stream;
  }

  @override
  Future<void> saveFuel(FuelDraft draft) async {
    if (failure case final failure?) {
      throw failure;
    }

    savedFuels.add(draft);
    publish([
      for (final fuel in _latest)
        if (fuel.id != draft.id) fuel,
      Fuel(
        id: draft.id ?? 'id-${draft.name}',
        name: draft.name,
        pricePerLiter: draft.pricePerLiter,
        pointsPerLiter: draft.pointsPerLiter,
        updatedAt: DateTime(2026, 10, 28, 19, 30),
      ),
    ]);
  }

  @override
  Future<void> deleteFuel(String id) async {
    if (failure case final failure?) {
      throw failure;
    }

    deletedFuels.add(id);
    publish([
      for (final fuel in _latest)
        if (fuel.id != id) fuel,
    ]);
  }
}
