import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absence/models/app_notification.dart';

void main() {
  group('AppNotification', () {
    final createdAt = DateTime.utc(2026, 12, 12, 14);

    test('constructor preserves supplied type and defaults read/entity id', () {
      final value = AppNotification(
        id: 'n1',
        userId: 'u1',
        type: 'info',
        title: 'Absence',
        body: 'Une absence a été signalée',
        createdAt: createdAt,
      );

      expect(value.type, 'info');
      expect(value.read, isFalse);
      expect(value.entityId, isNull);
    });

    test('fromMap converts timestamp and reads notification fields', () {
      final value = AppNotification.fromMap('n1', {
        'userId': 'u1',
        'type': 'absence',
        'title': 'Absence',
        'body': 'Une absence a été signalée',
        'entityId': 's1',
        'read': true,
        'createdAt': Timestamp.fromDate(createdAt),
      });

      expect(value.id, 'n1');
      expect(value.userId, 'u1');
      expect(value.type, 'absence');
      expect(value.entityId, 's1');
      expect(value.read, isTrue);
      expect(value.createdAt.isAtSameMomentAs(createdAt), isTrue);
    });

    test('fromMap applies defaults to type, read and entity id', () {
      final value = AppNotification.fromMap('n1', {
        'userId': 'u1',
        'title': 'Info',
        'body': 'Message',
        'createdAt': Timestamp.fromDate(createdAt),
      });

      expect(value.type, 'info');
      expect(value.read, isFalse);
      expect(value.entityId, isNull);
    });

    test('toMap excludes id and preserves Firestore-ready DateTime', () {
      final value = AppNotification(
        id: 'n1',
        userId: 'u1',
        type: 'decision',
        title: 'Décision',
        body: 'Votre réclamation a été traitée',
        createdAt: createdAt,
      );

      final map = value.toMap();
      expect(map['createdAt'], createdAt);
      expect(map.containsKey('id'), isFalse);
    });
  });
}
