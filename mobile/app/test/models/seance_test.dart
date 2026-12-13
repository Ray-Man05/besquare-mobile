import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absence/models/seance.dart';

void main() {
  group('Seance', () {
    final debut = DateTime.utc(2026, 12, 10, 8);
    final fin = DateTime.utc(2026, 12, 10, 10);

    test('applies constructor defaults and open/closed getters', () {
      final value = Seance(
        id: 's1',
        titre: 'Maths',
        classeId: 'c1',
        profId: 'p1',
        debut: debut,
        dureeMinutes: 120,
      );

      expect(value.maxDureeMinutes, 180);
      expect(value.statut, 'ouverte');
      expect(value.ouverteJusquaArret, isFalse);
      expect(value.estOuverte, isTrue);
      expect(value.estFermee, isFalse);
      expect(value.salle, isNull);
      expect(value.fin, isNull);
    });

    test('closed status is reflected by getters', () {
      final value = Seance(
        id: 's1',
        titre: 'Maths',
        classeId: 'c1',
        profId: 'p1',
        debut: debut,
        dureeMinutes: 120,
        statut: 'fermee',
      );

      expect(value.estOuverte, isFalse);
      expect(value.estFermee, isTrue);
    });

    test('fromMap converts timestamps and reads all fields', () {
      final value = Seance.fromMap('s1', {
        'titre': 'Maths',
        'classeId': 'c1',
        'profId': 'p1',
        'debut': Timestamp.fromDate(debut),
        'fin': Timestamp.fromDate(fin),
        'dureeMinutes': 90,
        'maxDureeMinutes': 150,
        'statut': 'fermee',
        'salle': 'B12',
        'ouverteJusquaArret': true,
      });

      expect(value.id, 's1');
      expect(value.debut.isAtSameMomentAs(debut), isTrue);
      expect(value.fin!.isAtSameMomentAs(fin), isTrue);
      expect(value.dureeMinutes, 90);
      expect(value.maxDureeMinutes, 150);
      expect(value.statut, 'fermee');
      expect(value.salle, 'B12');
      expect(value.ouverteJusquaArret, isTrue);
    });

    test('fromMap applies documented defaults for optional stored fields', () {
      final value = Seance.fromMap('s1', {
        'titre': 'Maths',
        'classeId': 'c1',
        'profId': 'p1',
        'debut': Timestamp.fromDate(debut),
      });

      expect(value.dureeMinutes, 120);
      expect(value.maxDureeMinutes, 180);
      expect(value.statut, 'ouverte');
      expect(value.ouverteJusquaArret, isFalse);
      expect(value.fin, isNull);
      expect(value.salle, isNull);
    });

    test('toMap returns DateTime values and excludes id', () {
      final value = Seance(
        id: 's1',
        titre: 'Maths',
        classeId: 'c1',
        profId: 'p1',
        debut: debut,
        fin: fin,
        dureeMinutes: 120,
      );

      final map = value.toMap();
      expect(map['debut'], debut);
      expect(map['fin'], fin);
      expect(map.containsKey('id'), isFalse);
    });
  });
}
