@Tags(['quality', 'conformity'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'class_diagram_conformity.dart';

void main() {
  const diagram = '''
    enum Role <<enumeration>> {
      admin
      customer
    }
    class Fuel
    class Wallet {
      + points : Decimal
      + nickname : String?
      + canDebit(points : Decimal) : bool
    }
    class FuelVolume {
      + liters : Decimal
    }
    class Discount {
      + amount : Decimal
    }
    Wallet "1" *-- "0..*" FuelVolume
    Wallet "1" *-- "0..1" Discount : nextDiscount
    FuelVolume "0..*" --> "1" Fuel
  ''';

  final model = ClassDiagramModel.parse([diagram]);

  List<String> differences(String source) {
    return model.differences(source, file: 'lib/core/domain/sample.dart');
  }

  group('attributes', () {
    test('accepts a class equal to the diagram', () {
      expect(
        differences('''
          class Wallet {
            final Decimal points;
            final String? nickname;
          }
        '''),
        isEmpty,
      );
    });

    test('reports an attribute of the diagram missing in the code', () {
      expect(
        differences('''
          class Wallet {
            final Decimal points;
          }
        '''),
        ['lib/core/domain/sample.dart: Wallet.nickname is missing'],
      );
    });

    test('reports an attribute of the code missing in the diagram', () {
      expect(
        differences('''
          class Wallet {
            final Decimal points;
            final String? nickname;
            final int level;
          }
        '''),
        [
          'lib/core/domain/sample.dart: Wallet.level is not in the class diagram',
        ],
      );
    });

    test('reports an attribute with a different type', () {
      expect(
        differences('''
          class Wallet {
            final double points;
            final String? nickname;
          }
        '''),
        [
          'lib/core/domain/sample.dart: '
              'Wallet.points is double, expected Decimal',
        ],
      );
    });

    test('treats a nullable type as different from a non-nullable one', () {
      expect(
        differences('''
          class Wallet {
            final Decimal points;
            final String nickname;
          }
        '''),
        [
          'lib/core/domain/sample.dart: '
              'Wallet.nickname is String, expected String?',
        ],
      );
    });

    test('ignores methods, static fields and private classes', () {
      expect(
        differences('''
          class Wallet {
            static const limit = 10;
            final Decimal points;
            final String? nickname;

            bool canDebit(Decimal points) => true;
          }
          class _Helper {
            final int anything;
          }
        '''),
        isEmpty,
      );
    });
  });

  group('associations', () {
    test('accepts fields that implement the associations of the class', () {
      expect(
        differences('''
          class Wallet {
            final Decimal points;
            final String? nickname;
            final List<FuelVolume> volumes;
            final Discount? nextDiscount;
          }
          class FuelVolume {
            final Decimal liters;
            final Fuel fuel;
          }
        '''),
        isEmpty,
      );
    });

    test('reports an association field with the wrong multiplicity', () {
      expect(
        differences('''
          class FuelVolume {
            final Decimal liters;
            final List<Fuel> fuels;
          }
        '''),
        [
          'lib/core/domain/sample.dart: '
              'FuelVolume.fuels is not in the class diagram',
        ],
      );
    });

    test('reports an association field with a name other than its role', () {
      expect(
        differences('''
          class Wallet {
            final Decimal points;
            final String? nickname;
            final Discount? discount;
          }
        '''),
        [
          'lib/core/domain/sample.dart: '
              'Wallet.discount is not in the class diagram',
        ],
      );
    });
  });

  group('classes and enumerations', () {
    test('reports a class that is not in the diagrams', () {
      expect(differences('class Coupon {}'), [
        'lib/core/domain/sample.dart: Coupon is not in the class diagrams',
      ]);
    });

    test('reports enumeration values missing and left over', () {
      expect(differences('enum Role { admin, guest }'), [
        'lib/core/domain/sample.dart: Role.customer is missing',
        'lib/core/domain/sample.dart: Role.guest is not in the class diagram',
      ]);
    });
  });

  group('project', () {
    final projectModel = ClassDiagramModel.load(
      Directory('docs/diagramas/classes'),
    );

    test('reads the domain class diagrams cl01 to cl05', () {
      expect(projectModel.attributesOf('Wallet'), {'points': 'Decimal'});
      expect(projectModel.attributesOf('Discount'), contains('usedAt'));
      expect(projectModel.valuesOf('Role'), contains('station'));
    });

    test('the entities in lib/core/domain match the class diagrams', () {
      expect(
        projectModel.differencesInDirectory(Directory('lib/core/domain')),
        isEmpty,
      );
    });
  });
}
