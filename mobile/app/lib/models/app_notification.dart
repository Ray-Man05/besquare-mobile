/// Notification applicative (absence, réclamation, décision).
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

  factory AppNotification.fromMap(Map<String, dynamic> map) {
    return AppNotification(
      id: map['id'] as String,
      userId: map['userId'] as String,
      type: map['type'] as String? ?? 'info',
      title: map['title'] as String,
      body: map['body'] as String,
      entityId: map['entityId'] as String?,
      read: map['read'] as bool? ?? false,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'type': type,
      'title': title,
      'body': body,
      'entityId': entityId,
      'read': read,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  @override
  String toString() => 'AppNotification(id: $id, $title, read: $read)';
}
