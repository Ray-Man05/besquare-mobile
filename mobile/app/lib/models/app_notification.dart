import 'package:cloud_firestore/cloud_firestore.dart';

/// Notification applicative (absence, réclamation, décision), document
/// `notifications/{id}` ; chaque utilisateur ne lit que les siennes.
class AppNotification {
  final String id;
  final String userId;
  final String type; // 'absence' | 'complaint' | 'decision' | 'info'
  final String title;
  final String body;
  final String? entityId;
  final bool read;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.body,
    this.entityId,
    this.read = false,
    required this.createdAt,
  });

  AppNotification copyWith({
    String? id,
    String? userId,
    String? type,
    String? title,
    String? body,
    String? entityId,
    bool clearEntityId = false,
    bool? read,
    DateTime? createdAt,
  }) {
    return AppNotification(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      title: title ?? this.title,
      body: body ?? this.body,
      entityId: clearEntityId ? null : (entityId ?? this.entityId),
      read: read ?? this.read,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory AppNotification.fromMap(String id, Map<String, dynamic> map) {
    return AppNotification(
      id: id,
      userId: map['userId'] as String,
      type: map['type'] as String? ?? 'info',
      title: map['title'] as String,
      body: map['body'] as String,
      entityId: map['entityId'] as String?,
      read: map['read'] as bool? ?? false,
      createdAt: (map['createdAt'] as Timestamp).toDate(),
    );
  }

  // Firestore stocke les DateTime comme des Timestamp.
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'type': type,
      'title': title,
      'body': body,
      'entityId': entityId,
      'read': read,
      'createdAt': createdAt,
    };
  }
}
