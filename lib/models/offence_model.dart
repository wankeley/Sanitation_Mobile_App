class Offence {
  final String? id;
  final String violatorName;
  final String? violatorId;
  final String? contactInfo;
  final String description;
  final DateTime incidentDateTime;
  final double latitude;
  final double longitude;
  final String? photoPath;
  final String? inspectionId;
  final String status; // PENDING, APPROVED, REJECTED, COURT_REFERRAL
  final String? reportedBy; // Officer who reported this offence

  Offence({
    this.id,
    required this.violatorName,
    this.violatorId,
    this.contactInfo,
    required this.description,
    required this.incidentDateTime,
    required this.latitude,
    required this.longitude,
    this.photoPath,
    this.inspectionId,
    this.status = 'PENDING',
    this.reportedBy,
  });

  Offence copyWith({
    String? id,
    String? violatorName,
    String? violatorId,
    String? contactInfo,
    String? description,
    DateTime? incidentDateTime,
    double? latitude,
    double? longitude,
    String? photoPath,
    String? inspectionId,
    String? status,
    String? reportedBy,
  }) {
    return Offence(
      id: id ?? this.id,
      violatorName: violatorName ?? this.violatorName,
      violatorId: violatorId ?? this.violatorId,
      contactInfo: contactInfo ?? this.contactInfo,
      description: description ?? this.description,
      incidentDateTime: incidentDateTime ?? this.incidentDateTime,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      photoPath: photoPath ?? this.photoPath,
      inspectionId: inspectionId ?? this.inspectionId,
      status: status ?? this.status,
      reportedBy: reportedBy ?? this.reportedBy,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'violatorName': violatorName,
      'violator_name': violatorName,
      'violatorId': violatorId,
      'violator_id': violatorId,
      'contactInfo': contactInfo,
      'contact_info': contactInfo,
      'description': description,
      'incidentDateTime': incidentDateTime.toIso8601String(),
      'incident_date_time': incidentDateTime.toIso8601String(),
      'latitude': latitude,
      'longitude': longitude,
      'photoPath': photoPath,
      'photo_path': photoPath,
      'inspectionId': inspectionId,
      'inspection_id': inspectionId,
      'status': status,
      'reportedBy': reportedBy,
      'reported_by': reportedBy,
    };
  }

  Map<String, dynamic> toSupabaseMap() {
    return {
      if (id != null) 'id': id,
      'violator_name': violatorName,
      'violator_id': violatorId,
      'contact_info': contactInfo,
      'description': description,
      'incident_date_time': incidentDateTime.toIso8601String(),
      'latitude': latitude,
      'longitude': longitude,
      'photo_path': photoPath,
      'inspection_id': inspectionId,
      'status': status,
      'reported_by': reportedBy,
    };
  }

  factory Offence.fromMap(Map<String, dynamic> map) {
    final rawDate = map['incident_date_time'] ?? map['incidentDateTime'];
    DateTime dateVal = DateTime.now();
    if (rawDate != null) {
      dateVal = DateTime.tryParse(rawDate.toString()) ?? DateTime.now();
    }

    return Offence(
      id: map['id']?.toString(),
      violatorName: map['violator_name'] ?? map['violatorName'] ?? '',
      violatorId: (map['violator_id'] ?? map['violatorId'])?.toString(),
      contactInfo: map['contact_info'] ?? map['contactInfo'],
      description: map['description'] ?? '',
      incidentDateTime: dateVal,
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
      photoPath: map['photo_path'] ?? map['photoPath'],
      inspectionId: (map['inspection_id'] ?? map['inspectionId'])?.toString(),
      status: map['status'] ?? 'PENDING',
      reportedBy: (map['reported_by'] ?? map['reportedBy'])?.toString(),
    );
  }
}
