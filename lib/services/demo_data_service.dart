import 'package:uuid/uuid.dart';
import '../models/app_notification_model.dart';
import '../models/inspection_model.dart';
import '../models/issue_model.dart';
import '../models/offence_model.dart';
import '../models/user_model.dart';

/// In-memory demo data store enabling offline exploration of SaniTrack
/// for both Officer and Supervisor roles with zero backend setup.
class DemoDataService {
  static const String demoOfficerId = 'demo-officer-001';
  static const String demoOfficerEmail = 'officer@sanitrack.com';
  static const String demoOfficerPassword = 'password123';

  static const String demoSupervisorId = 'demo-supervisor-001';
  static const String demoSupervisorEmail = 'supervisor@sanitrack.com';
  static const String demoSupervisorPassword = 'password123';

  static final DemoDataService instance = DemoDataService._init();
  final Uuid _uuid = const Uuid();

  late List<User> _users;
  late List<SanitationInspection> _inspections;
  late List<Offence> _offences;
  late List<AppNotification> _notifications;
  late List<Issue> _issues;

  DemoDataService._init() {
    reset();
  }

  /// Checks whether the email belongs to one of the built-in demo accounts.
  bool isDemoEmail(String email) {
    final normalized = email.trim().toLowerCase();
    return normalized == demoOfficerEmail || normalized == demoSupervisorEmail;
  }

  /// Checks whether the supplied credentials match a built-in demo account.
  User? authenticateDemoCredentials(String email, String password) {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail == demoOfficerEmail && password == demoOfficerPassword) {
      return getUserById(demoOfficerId) ?? _buildDefaultOfficer();
    }
    if (normalizedEmail == demoSupervisorEmail && password == demoSupervisorPassword) {
      return getUserById(demoSupervisorId) ?? _buildDefaultSupervisor();
    }
    return null;
  }

  User getDemoUser(UserRole role) {
    if (role == UserRole.SUPERVISOR || role == UserRole.ADMIN) {
      return getUserById(demoSupervisorId) ?? _buildDefaultSupervisor();
    }
    return getUserById(demoOfficerId) ?? _buildDefaultOfficer();
  }

  User _buildDefaultOfficer() => User(
        id: demoOfficerId,
        fullName: 'Kofi Mensah',
        email: demoOfficerEmail,
        phoneNumber: '+233 24 123 4567',
        role: UserRole.OFFICER,
        patrolArea: 'Central Market Zone, Accra',
      );

  User _buildDefaultSupervisor() => User(
        id: demoSupervisorId,
        fullName: 'Ama Osei',
        email: demoSupervisorEmail,
        phoneNumber: '+233 20 987 6543',
        role: UserRole.SUPERVISOR,
        patrolArea: 'Greater Accra Metro',
      );

  /// Resets all demo entities back to a realistic initial snapshot.
  void reset() {
    final now = DateTime.now();

    _users = [
      _buildDefaultOfficer(),
      User(
        id: 'demo-officer-002',
        fullName: 'Kwame Boateng',
        email: 'kwame.boateng@sanitrack.com',
        phoneNumber: '+233 24 555 0192',
        role: UserRole.OFFICER,
        patrolArea: 'Osu & Labone Corridor',
      ),
      User(
        id: 'demo-officer-003',
        fullName: 'Abena Mensah',
        email: 'abena.mensah@sanitrack.com',
        phoneNumber: '+233 27 889 4410',
        role: UserRole.OFFICER,
        patrolArea: 'Kaneshie & Circle Sector',
      ),
      _buildDefaultSupervisor(),
    ];

    _inspections = [
      SanitationInspection(
        id: 'demo-insp-001',
        premisesName: 'Makola Market Block C',
        address: 'Kojo Thompson Rd, Central Accra',
        latitude: 5.5481,
        longitude: -0.2072,
        inspectionDateTime: now.subtract(const Duration(days: 1, hours: 3)),
        findings:
            'Satisfactory: Waste bins emptied on schedule, drainage channels cleared, and vendor stalls maintained cleanly.',
        photoPaths: const [],
        inspectorId: demoOfficerId,
        status: 'COMPLETED',
      ),
      SanitationInspection(
        id: 'demo-insp-002',
        premisesName: 'Kaneshie Market Food Court',
        address: 'Graphic Rd, Kaneshie, Accra',
        latitude: 5.5653,
        longitude: -0.2367,
        inspectionDateTime: now.subtract(const Duration(hours: 6)),
        findings:
            'Needs Improvement: Grease trap requires servicing and two secondary waste skips are near full capacity.',
        photoPaths: const [],
        inspectorId: demoOfficerId,
        status: 'IN_PROGRESS',
      ),
      SanitationInspection(
        id: 'demo-insp-003',
        premisesName: 'Osu Oxford Street Plaza',
        address: 'Cantonments Rd, Osu, Accra',
        latitude: 5.5560,
        longitude: -0.1816,
        inspectionDateTime: now.add(const Duration(hours: 4)),
        findings: 'Scheduled routine compliance audit covering refuse storage and drain outlets.',
        photoPaths: const [],
        inspectorId: demoOfficerId,
        status: 'PLANNED',
      ),
      SanitationInspection(
        id: 'demo-insp-004',
        premisesName: 'Circle Interchange Terminal',
        address: 'Kwame Nkrumah Ave, Accra',
        latitude: 5.5698,
        longitude: -0.2141,
        inspectionDateTime: now.subtract(const Duration(days: 3)),
        findings:
            'Non-compliant: Open dumping observed behind bus bay 4; cleanup directive issued to terminal operator.',
        photoPaths: const [],
        inspectorId: 'demo-officer-003',
        status: 'COMPLETED',
      ),
      SanitationInspection(
        id: 'demo-insp-005',
        premisesName: 'Jamestown Harbour Landing',
        address: 'High St, Jamestown, Accra',
        latitude: 5.5333,
        longitude: -0.2130,
        inspectionDateTime: now.subtract(const Duration(days: 5)),
        findings:
            'Satisfactory: Community volunteers cleared shoreline debris and installed covered collection drums.',
        photoPaths: const [],
        inspectorId: 'demo-officer-002',
        status: 'COMPLETED',
      ),
      SanitationInspection(
        id: 'demo-insp-006',
        premisesName: 'Madina Central Market Annex',
        address: 'Atomic Rd, Madina, Accra',
        latitude: 5.6731,
        longitude: -0.1666,
        inspectionDateTime: now.add(const Duration(days: 1)),
        findings: 'Follow-up sanitation inspection requested by metro supervisor.',
        photoPaths: const [],
        inspectorId: demoOfficerId,
        status: 'PLANNED',
      ),
    ];

    _offences = [
      Offence(
        id: 'demo-off-001',
        violatorName: 'Yaw Darko',
        violatorId: 'GHA-718492014-2',
        contactInfo: '+233 24 700 1122',
        description:
            'Commercial waste illegally dumped beside storm drain behind Makola Market Block A.',
        incidentDateTime: now.subtract(const Duration(hours: 8)),
        latitude: 5.5495,
        longitude: -0.2089,
        status: 'PENDING',
        reportedBy: demoOfficerId,
      ),
      Offence(
        id: 'demo-off-002',
        violatorName: 'FreshCatch Foods Ltd',
        violatorId: 'CS-094481202',
        contactInfo: '+233 30 222 8901',
        description:
            'Untreated fish-processing wastewater discharged directly into open roadside gutter.',
        incidentDateTime: now.subtract(const Duration(days: 2)),
        latitude: 5.5572,
        longitude: -0.1844,
        status: 'PENDING',
        reportedBy: 'demo-officer-002',
      ),
      Offence(
        id: 'demo-off-003',
        violatorName: 'Samuel Adjei',
        violatorId: 'GHA-445190822-7',
        contactInfo: '+233 20 441 9980',
        description:
            'Repeated failure to maintain covered refuse bins at roadside eatery after prior written warning.',
        incidentDateTime: now.subtract(const Duration(days: 4)),
        latitude: 5.5668,
        longitude: -0.2335,
        status: 'APPROVED',
        reportedBy: demoOfficerId,
      ),
      Offence(
        id: 'demo-off-004',
        violatorName: 'MetroBuild Contractors',
        violatorId: 'CS-118204775',
        contactInfo: '+233 24 310 6654',
        description:
            'Construction rubble obstructing pedestrian drainage culvert for over 10 days despite notice.',
        incidentDateTime: now.subtract(const Duration(days: 6)),
        latitude: 5.5712,
        longitude: -0.2118,
        status: 'COURT_REFERRAL',
        reportedBy: demoOfficerId,
      ),
      Offence(
        id: 'demo-off-005',
        violatorName: 'Akosua Frimpong',
        violatorId: 'GHA-992014331-5',
        contactInfo: '+233 27 654 2210',
        description:
            'Initial complaint dismissed after verification showed refuse belonged to adjacent municipal skip.',
        incidentDateTime: now.subtract(const Duration(days: 9)),
        latitude: 5.6695,
        longitude: -0.1688,
        status: 'REJECTED',
        reportedBy: 'demo-officer-003',
      ),
    ];

    _notifications = [
      AppNotification(
        id: 'demo-notif-001',
        title: 'New Inspection Assigned',
        message: 'You have been assigned to inspect Osu Oxford Street Plaza today.',
        type: 'inspection_assigned',
        relatedId: 'demo-insp-003',
        forUserId: demoOfficerId,
        isRead: false,
        createdAt: now.subtract(const Duration(minutes: 45)),
      ),
      AppNotification(
        id: 'demo-notif-002',
        title: 'Case Approved',
        message: 'Your offence report against Samuel Adjei has been approved.',
        type: 'case_approved',
        relatedId: 'demo-off-003',
        forUserId: demoOfficerId,
        isRead: false,
        createdAt: now.subtract(const Duration(hours: 5)),
      ),
      AppNotification(
        id: 'demo-notif-003',
        title: 'Pending Case Review',
        message: 'Yaw Darko violation report submitted by Kofi Mensah awaits approval.',
        type: 'new_offence',
        relatedId: 'demo-off-001',
        forUserId: demoSupervisorId,
        isRead: false,
        createdAt: now.subtract(const Duration(hours: 8)),
      ),
      AppNotification(
        id: 'demo-notif-004',
        title: 'Inspection Completed',
        message: 'Makola Market Block C inspection was marked completed by Kofi Mensah.',
        type: 'inspection_completed',
        relatedId: 'demo-insp-001',
        forUserId: demoSupervisorId,
        isRead: true,
        createdAt: now.subtract(const Duration(days: 1)),
      ),
    ];

    _issues = [];
  }

  // ── USERS ────────────────────────────────────────────────────────────────

  User? getUserById(String id) {
    for (final user in _users) {
      if (user.id == id) return user;
    }
    return null;
  }

  List<User> getAllUsers() {
    final copy = List<User>.from(_users);
    copy.sort((a, b) => a.fullName.compareTo(b.fullName));
    return copy;
  }

  List<User> getOfficers() {
    return getAllUsers().where((u) => u.role == UserRole.OFFICER).toList();
  }

  int getUserCountByRole(String role) {
    return _users.where((u) => u.role.name.toUpperCase() == role.toUpperCase()).length;
  }

  User createUser(User user) {
    final created = user.copyWith(id: user.id ?? _uuid.v4());
    _users.add(created);
    return created;
  }

  void updateUser(User user) {
    final index = _users.indexWhere((u) => u.id == user.id);
    if (index != -1) {
      _users[index] = user;
    } else {
      _users.add(user.copyWith(id: user.id ?? _uuid.v4()));
    }
  }

  void deleteUser(String id) {
    _users.removeWhere((u) => u.id == id);
  }

  // ── INSPECTIONS ──────────────────────────────────────────────────────────

  List<SanitationInspection> getInspections() {
    final copy = List<SanitationInspection>.from(_inspections);
    copy.sort((a, b) => b.inspectionDateTime.compareTo(a.inspectionDateTime));
    return copy;
  }

  List<SanitationInspection> getInspectionsByOfficer(String officerId) {
    return getInspections().where((i) => i.inspectorId == officerId).toList();
  }

  List<SanitationInspection> getInspectionsByDateRange(DateTime start, DateTime end) {
    final startBound = DateTime(start.year, start.month, start.day);
    final endBound = DateTime(end.year, end.month, end.day, 23, 59, 59, 999);
    return getInspections()
        .where((i) =>
            !i.inspectionDateTime.isBefore(startBound) &&
            !i.inspectionDateTime.isAfter(endBound))
        .toList();
  }

  SanitationInspection insertInspection(SanitationInspection inspection) {
    final created = inspection.copyWith(id: inspection.id ?? _uuid.v4());
    _inspections.insert(0, created);
    return created;
  }

  void updateInspection(SanitationInspection inspection) {
    final index = _inspections.indexWhere((i) => i.id == inspection.id);
    if (index == -1) {
      throw StateError('Inspection not found.');
    }
    _inspections[index] = inspection;
  }

  void updateInspectionStatus(String inspectionId, String status) {
    final index = _inspections.indexWhere((i) => i.id == inspectionId);
    if (index == -1) {
      throw StateError('Inspection not found.');
    }
    _inspections[index] = _inspections[index].copyWith(status: status);
  }

  void assignInspection(String inspectionId, String officerId) {
    final index = _inspections.indexWhere((i) => i.id == inspectionId);
    if (index == -1) {
      throw StateError('Inspection not found.');
    }
    _inspections[index] = _inspections[index].copyWith(
      inspectorId: officerId,
      status: 'PLANNED',
    );
  }

  // ── OFFENCES ─────────────────────────────────────────────────────────────

  List<Offence> getAllOffences() {
    final copy = List<Offence>.from(_offences);
    copy.sort((a, b) => b.incidentDateTime.compareTo(a.incidentDateTime));
    return copy;
  }

  List<Offence> getOffencesByOfficer(String officerId) {
    return getAllOffences().where((o) => o.reportedBy == officerId).toList();
  }

  List<Offence> getOffencesByDateRange(DateTime start, DateTime end) {
    final startBound = DateTime(start.year, start.month, start.day);
    final endBound = DateTime(end.year, end.month, end.day, 23, 59, 59, 999);
    return getAllOffences()
        .where((o) =>
            !o.incidentDateTime.isBefore(startBound) &&
            !o.incidentDateTime.isAfter(endBound))
        .toList();
  }

  int getCasesThisWeek() {
    final weekAgo = DateTime.now().subtract(const Duration(days: 7));
    return _offences.where((o) => !o.incidentDateTime.isBefore(weekAgo)).length;
  }

  Offence insertOffence(Offence offence) {
    final created = offence.copyWith(id: offence.id ?? _uuid.v4());
    _offences.insert(0, created);
    return created;
  }

  void updateOffenceStatus(String caseId, String status) {
    final index = _offences.indexWhere((o) => o.id == caseId);
    if (index == -1) {
      throw StateError('Offence record not found.');
    }
    _offences[index] = _offences[index].copyWith(status: status);
  }

  // ── NOTIFICATIONS ────────────────────────────────────────────────────────

  List<AppNotification> getNotificationsForUser(String? userId, {int limit = 50}) {
    final filtered = _notifications.where((n) {
      if (n.forUserId == null) return true;
      return userId != null && n.forUserId == userId;
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    if (filtered.length > limit) {
      return filtered.sublist(0, limit);
    }
    return filtered;
  }

  int getUnreadNotificationCount(String? userId) {
    return getNotificationsForUser(userId, limit: 1000)
        .where((n) => !n.isRead)
        .length;
  }

  AppNotification insertNotification(AppNotification notification) {
    final created = AppNotification(
      id: notification.id ?? _uuid.v4(),
      title: notification.title,
      message: notification.message,
      type: notification.type,
      relatedId: notification.relatedId,
      forUserId: notification.forUserId,
      isRead: notification.isRead,
      createdAt: notification.createdAt,
    );
    _notifications.insert(0, created);
    return created;
  }

  void markNotificationAsRead(String notificationId) {
    final index = _notifications.indexWhere((n) => n.id == notificationId);
    if (index != -1) {
      _notifications[index] = _notifications[index].copyWith(isRead: true);
    }
  }

  void markAllNotificationsAsRead(String? userId) {
    for (int i = 0; i < _notifications.length; i++) {
      final n = _notifications[i];
      if (!n.isRead && (n.forUserId == null || (userId != null && n.forUserId == userId))) {
        _notifications[i] = n.copyWith(isRead: true);
      }
    }
  }

  void notifyAllSupervisors(String title, String message, String type, {String? relatedId}) {
    for (final user in _users) {
      if (user.role == UserRole.SUPERVISOR || user.role == UserRole.ADMIN) {
        if (user.id != null) {
          insertNotification(AppNotification(
            title: title,
            message: message,
            type: type,
            relatedId: relatedId,
            forUserId: user.id,
          ));
        }
      }
    }
  }

  // ── ISSUES / SUPPORT TICKETS ─────────────────────────────────────────────

  Issue insertIssue(Issue issue) {
    final created = Issue(
      id: issue.id ?? _uuid.v4(),
      title: issue.title,
      description: issue.description,
      status: issue.status,
      assignedUserId: issue.assignedUserId,
      updatedAt: issue.updatedAt,
    );
    _issues.insert(0, created);
    return created;
  }

  List<Issue> getIssues() => List<Issue>.from(_issues);
}
