class Issue {
  final String? id;
  final String title;
  final String description;
  final String status; // OPEN, IN_PROGRESS, RESOLVED, CLOSED
  final String? assignedUserId;
  final DateTime updatedAt;

  Issue({
    this.id,
    required this.title,
    required this.description,
    this.status = 'OPEN',
    this.assignedUserId,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'description': description,
      'status': status,
      'assignedUserId': assignedUserId,
      'assigned_user_id': assignedUserId,
      'updatedAt': updatedAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  Map<String, dynamic> toSupabaseMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'description': description,
      'status': status,
      'assigned_user_id': assignedUserId,
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory Issue.fromMap(Map<String, dynamic> map) {
    final rawDate = map['updated_at'] ?? map['updatedAt'];
    DateTime dateVal = DateTime.now();
    if (rawDate != null) {
      dateVal = DateTime.tryParse(rawDate.toString()) ?? DateTime.now();
    }

    return Issue(
      id: map['id']?.toString(),
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      status: map['status'] ?? 'OPEN',
      assignedUserId: (map['assigned_user_id'] ?? map['assignedUserId'])?.toString(),
      updatedAt: dateVal,
    );
  }
}
