class AppNotification {
  final String? id;
  final String title;
  final String message;
  final String type; // inspection_completed, status_changed, new_offence, case_approved, case_rejected, court_referral
  final String? relatedId;
  final String? forUserId; // null = for all users
  final bool isRead;
  final DateTime createdAt;

  AppNotification({
    this.id,
    required this.title,
    required this.message,
    required this.type,
    this.relatedId,
    this.forUserId,
    this.isRead = false,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'message': message,
      'type': type,
      'relatedId': relatedId,
      'related_id': relatedId,
      'forUserId': forUserId,
      'for_user_id': forUserId,
      'isRead': isRead ? 1 : 0,
      'is_read': isRead,
      'createdAt': createdAt.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
    };
  }

  Map<String, dynamic> toSupabaseMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'message': message,
      'type': type,
      'related_id': relatedId,
      'for_user_id': forUserId,
      'is_read': isRead,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory AppNotification.fromMap(Map<String, dynamic> map) {
    final rawDate = map['created_at'] ?? map['createdAt'];
    DateTime dateVal = DateTime.now();
    if (rawDate != null) {
      dateVal = DateTime.tryParse(rawDate.toString()) ?? DateTime.now();
    }

    bool readBool = false;
    final isReadVal = map['is_read'] ?? map['isRead'];
    if (isReadVal is bool) {
      readBool = isReadVal;
    } else if (isReadVal is int) {
      readBool = isReadVal == 1;
    }

    return AppNotification(
      id: map['id']?.toString(),
      title: map['title'] as String? ?? '',
      message: map['message'] as String? ?? '',
      type: map['type'] as String? ?? '',
      relatedId: (map['related_id'] ?? map['relatedId'])?.toString(),
      forUserId: (map['for_user_id'] ?? map['forUserId'])?.toString(),
      isRead: readBool,
      createdAt: dateVal,
    );
  }

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      title: title,
      message: message,
      type: type,
      relatedId: relatedId,
      forUserId: forUserId,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }
}
