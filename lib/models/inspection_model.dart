class SanitationInspection {
  final String? id;
  final String premisesName;
  final String address;
  final double latitude;
  final double longitude;
  final DateTime inspectionDateTime;
  final String findings;
  final List<String> photoPaths;
  final String inspectorId;
  final String status; // PLANNED, IN_PROGRESS, COMPLETED

  SanitationInspection({
    this.id,
    required this.premisesName,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.inspectionDateTime,
    required this.findings,
    required this.photoPaths,
    required this.inspectorId,
    this.status = 'PLANNED',
  });

  SanitationInspection copyWith({
    String? id,
    String? premisesName,
    String? address,
    double? latitude,
    double? longitude,
    DateTime? inspectionDateTime,
    String? findings,
    List<String>? photoPaths,
    String? inspectorId,
    String? status,
  }) {
    return SanitationInspection(
      id: id ?? this.id,
      premisesName: premisesName ?? this.premisesName,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      inspectionDateTime: inspectionDateTime ?? this.inspectionDateTime,
      findings: findings ?? this.findings,
      photoPaths: photoPaths ?? List<String>.from(this.photoPaths),
      inspectorId: inspectorId ?? this.inspectorId,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'premisesName': premisesName,
      'premises_name': premisesName,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'inspectionDateTime': inspectionDateTime.toIso8601String(),
      'inspection_date_time': inspectionDateTime.toIso8601String(),
      'findings': findings,
      'photoPaths': photoPaths.join(','),
      'photo_paths': photoPaths.join(','),
      'inspectorId': inspectorId,
      'inspector_id': inspectorId,
      'status': status,
    };
  }

  Map<String, dynamic> toSupabaseMap() {
    return {
      if (id != null) 'id': id,
      'premises_name': premisesName,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'inspection_date_time': inspectionDateTime.toIso8601String(),
      'findings': findings,
      'photo_paths': photoPaths.join(','),
      'inspector_id': inspectorId,
      'status': status,
    };
  }

  factory SanitationInspection.fromMap(Map<String, dynamic> map) {
    final rawPhotos = map['photo_paths'] ?? map['photoPaths'] ?? '';
    List<String> photosList = [];
    if (rawPhotos is String && rawPhotos.isNotEmpty) {
      photosList = rawPhotos.split(',').where((p) => p.isNotEmpty).toList();
    } else if (rawPhotos is List) {
      photosList = rawPhotos.map((e) => e.toString()).where((p) => p.isNotEmpty).toList();
    }

    final rawDate = map['inspection_date_time'] ?? map['inspectionDateTime'];
    DateTime dateVal = DateTime.now();
    if (rawDate != null) {
      dateVal = DateTime.tryParse(rawDate.toString()) ?? DateTime.now();
    }

    return SanitationInspection(
      id: map['id']?.toString(),
      premisesName: map['premises_name'] ?? map['premisesName'] ?? '',
      address: map['address'] ?? '',
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
      inspectionDateTime: dateVal,
      findings: map['findings'] ?? '',
      photoPaths: photosList,
      inspectorId: (map['inspector_id'] ?? map['inspectorId'] ?? '').toString(),
      status: map['status'] ?? 'PLANNED',
    );
  }
}
