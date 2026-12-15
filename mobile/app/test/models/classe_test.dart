import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absence/models/classe.dart';

void main() {
  group('Classe', () {
    final createdAt = DateTime.utc(2026, 12, 1, 10);

    test('uses empty membership lists by default', () {
      const value = Classe(id: 'c1', nom: 'G1', code: 'G-01');
      expect(value.profIds, isEmpty);
      expect(value.studentIds, isEmpty);
      expect(value.createdAt, isNull);
    });

    test('fromMap reads Timestamp and membership lists', () {
      final value = Classe.fromMap('c1', {
        'nom': 'G1',
        'code': 'G-01',
        'profIds': ['p1'],
        'studentIds': ['s1', 's2'],
        'createdAt': Timestamp.fromDate(createdAt),
      });

      expect(value.id, 'c1');
      expect(value.profIds, ['p1']);
      expect(value.studentIds, ['s1', 's2']);
      expect(value.createdAt!.isAtSameMomentAs(createdAt), isTrue);
    });

    test('fromMap defaults missing membership lists to empty lists', () {
      final value = Classe.fromMap('c1', {'nom': 'G1', 'code': 'G-01'});
      expect(value.profIds, isEmpty);
      expect(value.studentIds, isEmpty);
      expect(value.createdAt, isNull);
    });

    test('toMap returns DateTime for Firestore serialization and excludes id', () {
      final value = Classe(
        id: 'c1',
        nom: 'G1',
        code: 'G-01',
        profIds: const ['p1'],
        studentIds: const ['s1'],
        createdAt: createdAt,
      );

      final map = value.toMap();
      expect(map['createdAt'], createdAt);
      expect(map['profIds'], ['p1']);
      expect(map['studentIds'], ['s1']);
      expect(map.containsKey('id'), isFalse);
    });
  });
}
