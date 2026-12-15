import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absence/models/reclamation.dart';

void main() {
  group('Reclamation', () {
    final submittedAt = DateTime.utc(2026, 12, 10, 9);
    final reviewedAt = DateTime.utc(2026, 12, 11, 12);

    test('defaults status to pending and review fields to null', () {
      final value = Reclamation(
        id: 'r1',
        etudiantId: 'u1',
        seanceId: 's1',
        text: 'J’étais présent',
        dateReclamation: submittedAt,
      );

      expect(value.statut, 'pending');
      expect(value.raison, isNull);
      expect(value.reviewedBy, isNull);
      expect(value.reviewedAt, isNull);
      expect(value.reviewReason, isNull);
    });

    test('fromMap converts submission and review timestamps', () {
      final value = Reclamation.fromMap('r1', {
        'etudiantId': 'u1',
        'seanceId': 's1',
        'text': 'J’étais présent',
        'raison': 'Erreur de pointage',
        'statut': 'accepted',
        'dateReclamation': Timestamp.fromDate(submittedAt),
        'reviewedBy': 'p1',
        'reviewedAt': Timestamp.fromDate(reviewedAt),
        'reviewReason': 'Présence confirmée',
      });

      expect(value.id, 'r1');
      expect(value.dateReclamation.isAtSameMomentAs(submittedAt), isTrue);
      expect(value.reviewedAt!.isAtSameMomentAs(reviewedAt), isTrue);
      expect(value.statut, 'accepted');
      expect(value.reviewedBy, 'p1');
      expect(value.reviewReason, 'Présence confirmée');
    });

    test('fromMap defaults missing status and keeps review fields nullable', () {
      final value = Reclamation.fromMap('r1', {
        'etudiantId': 'u1',
        'seanceId': 's1',
        'text': 'Réclamation',
        'dateReclamation': Timestamp.fromDate(submittedAt),
      });

      expect(value.statut, 'pending');
      expect(value.raison, isNull);
      expect(value.reviewedBy, isNull);
      expect(value.reviewedAt, isNull);
      expect(value.reviewReason, isNull);
    });

    test('toMap returns DateTime values and excludes id', () {
      final value = Reclamation(
        id: 'r1',
        etudiantId: 'u1',
        seanceId: 's1',
        text: 'Réclamation',
        dateReclamation: submittedAt,
        reviewedAt: reviewedAt,
      );

      final map = value.toMap();
      expect(map['dateReclamation'], submittedAt);
      expect(map['reviewedAt'], reviewedAt);
      expect(map.containsKey('id'), isFalse);
    });
  });
}
