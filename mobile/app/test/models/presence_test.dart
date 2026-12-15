import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absence/models/presence.dart';

void main() {
  group('Presence', () {
    final timestamp = DateTime.utc(2026, 12, 10, 8, 30);

    test('builds the deterministic document id', () {
      expect(Presence.idFor('session-1', 'student-2'), 'session-1_student-2');
    });

    test('maps known attendance methods to labels', () {
      const cases = {
        'face': 'Face',
        'voice': 'Voix',
        'qr': 'QR',
        'manuel': 'Manuel',
      };

      for (final entry in cases.entries) {
        final value = Presence(
          id: 'a1',
          etudiantId: 'u1',
          seanceId: 's1',
          statut: 'present',
          methode: entry.key,
          timestamp: DateTime.utc(2026),
        );
        expect(value.methodeLibelle, entry.value);
      }
    });

    test('unknown methods use the manual label', () {
      final value = Presence(
        id: 'a1',
        etudiantId: 'u1',
        seanceId: 's1',
        statut: 'present',
        methode: 'unknown',
        timestamp: timestamp,
      );
      expect(value.methodeLibelle, 'Manuel');
    });

    test('fromMap converts Timestamp and numeric score to double', () {
      final value = Presence.fromMap('a1', {
        'etudiantId': 'u1',
        'seanceId': 's1',
        'statut': 'present',
        'methode': 'face',
        'timestamp': Timestamp.fromDate(timestamp),
        'score': 1,
        'modelVersion': 'v1',
        'checkedByHuman': true,
      });

      expect(value.id, 'a1');
      expect(value.timestamp.isAtSameMomentAs(timestamp), isTrue);
      expect(value.score, 1.0);
      expect(value.score, isA<double>());
      expect(value.modelVersion, 'v1');
      expect(value.checkedByHuman, isTrue);
    });

    test('fromMap applies defaults to optional metadata', () {
      final value = Presence.fromMap('a1', {
        'etudiantId': 'u1',
        'seanceId': 's1',
        'statut': 'absent',
        'methode': 'manuel',
        'timestamp': Timestamp.fromDate(timestamp),
      });

      expect(value.checkedByHuman, isFalse);
      expect(value.score, isNull);
      expect(value.modelVersion, isNull);
    });

    test('toMap returns DateTime and excludes id', () {
      final value = Presence(
        id: 'a1',
        etudiantId: 'u1',
        seanceId: 's1',
        statut: 'present',
        methode: 'qr',
        timestamp: timestamp,
      );

      final map = value.toMap();
      expect(map['timestamp'], timestamp);
      expect(map.containsKey('id'), isFalse);
    });
  });
}
