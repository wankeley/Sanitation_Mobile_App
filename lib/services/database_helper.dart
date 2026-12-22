import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;
import '../models/app_notification_model.dart';
import '../models/inspection_model.dart';
import '../models/issue_model.dart';
import '../models/offence_model.dart';
import '../models/user_model.dart';
import 'demo_data_service.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();

  DatabaseHelper._init();

  bool _isDemoMode = false;
  bool get isDemoMode => _isDemoMode;

  /// Increments whenever data changes so embedded tabs & badges stay in sync automatically.
  final ValueNotifier<int> dataRevision = ValueNotifier<int>(0);

  void _notifyDataChanged() {
    dataRevision.value++;
  }

  void setDemoMode(bool enabled) {
    _isDemoMode = enabled;
  }

  /// Resets demo data back to its initial seeded state and notifies listeners.
  void resetDemoData() {
    _demo.reset();
    _notifyDataChanged();
  }

  DemoDataService get _demo => DemoDataService.instance;

  SupabaseClient get supabase => Supabase.instance.client;

  // ─── AUTH & PROFILE OPERATIONS ──────────────────────────────────────────

  /// Immediately enters Demo Mode for the requested role (Officer or Supervisor).
  Future<User> loginAsDemo(UserRole role) async {
    _isDemoMode = true;
    final user = _demo.getDemoUser(role);
    _notifyDataChanged();
    return user;
  }

  /// Sign in user with Supabase Auth and retrieve profile.
  /// Built-in demo credentials activate Demo Mode cleanly.
  Future<User?> login(String email, String password) async {
    final trimmedEmail = email.trim();
    final demoMatch = _demo.authenticateDemoCredentials(trimmedEmail, password);

    if (demoMatch != null) {
      _isDemoMode = true;
      _notifyDataChanged();
      return demoMatch;
    }

    if (_demo.isDemoEmail(trimmedEmail)) {
      throw Exception(
        'Incorrect password for demo account. Use "${DemoDataService.demoOfficerPassword}".',
      );
    }

    _isDemoMode = false;
    try {
      final response = await supabase.auth.signInWithPassword(
        email: trimmedEmail,
        password: password,
      );

      if (response.user == null) return null;

      final userId = response.user!.id;
      final profile = await getUserById(userId);
      if (profile != null) return profile;

      // Fallback: construct User object from Supabase Auth metadata
      final meta = response.user!.userMetadata ?? {};
      final roleStr = meta['role'] ?? 'OFFICER';
      final newUser = User(
        id: userId,
        fullName: meta['full_name'] ?? _emailPrefix(trimmedEmail),
        email: trimmedEmail,
        phoneNumber: meta['phone_number']?.toString(),
        role: UserRole.values.firstWhere(
          (e) => e.name.toUpperCase() == roleStr.toString().toUpperCase(),
          orElse: () => UserRole.OFFICER,
        ),
        patrolArea: meta['patrol_area']?.toString(),
      );

      await _upsertProfile(newUser);
      return newUser;
    } on AuthException catch (e) {
      debugPrint('Supabase Auth Error: ${e.message}');
      throw Exception(e.message);
    } catch (e) {
      debugPrint('Login Error: $e');
      rethrow;
    }
  }

  /// Register a new user with Supabase Auth & create profile.
  Future<User?> signUp({
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
    String? phoneNumber,
    String? patrolArea,
  }) async {
    try {
      final response = await supabase.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'full_name': fullName.trim(),
          'role': role.name,
          'phone_number': phoneNumber,
          'patrol_area': patrolArea,
        },
      );

      final user = response.user;
      if (user == null) return null;

      final newUser = User(
        id: user.id,
        fullName: fullName.trim(),
        email: email.trim(),
        phoneNumber: phoneNumber,
        role: role,
        patrolArea: patrolArea,
      );

      await _upsertProfile(newUser);
      _notifyDataChanged();
      return newUser;
    } on AuthException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      debugPrint('SignUp Error: $e');
      rethrow;
    }
  }

  /// Creates a new user. In Demo Mode, adds directly to the in-memory directory.
  Future<User> createUser(User user) async {
    if (_isDemoMode) {
      final created = _demo.createUser(user);
      _notifyDataChanged();
      return created;
    }
    try {
      if (user.password != null && user.password!.isNotEmpty) {
        final created = await signUp(
          fullName: user.fullName,
          email: user.email,
          password: user.password!,
          role: user.role,
          phoneNumber: user.phoneNumber,
          patrolArea: user.patrolArea,
        );
        if (created == null) {
          throw Exception('Could not create user account.');
        }
        return created;
      } else {
        await supabase.from('profiles').upsert(user.toSupabaseMap());
        _notifyDataChanged();
        return user;
      }
    } catch (e) {
      debugPrint('createUser Error: $e');
      rethrow;
    }
  }

  /// Updates the currently signed-in user's password.
  Future<void> updatePassword(String newPassword) async {
    if (newPassword.length < 6) {
      throw Exception('Password must be at least 6 characters long.');
    }
    if (_isDemoMode) {
      return;
    }
    try {
      await supabase.auth.updateUser(UserAttributes(password: newPassword));
    } on AuthException catch (e) {
      throw Exception(e.message);
    }
  }

  /// Get current user profile from active Supabase session.
  Future<User?> getCurrentUserProfile() async {
    if (_isDemoMode) return null;
    try {
      final currentUser = supabase.auth.currentUser;
      if (currentUser == null) return null;
      return await getUserById(currentUser.id);
    } catch (e) {
      debugPrint('getCurrentUserProfile Error: $e');
      return null;
    }
  }

  Future<void> signOut() async {
    if (_isDemoMode) {
      _isDemoMode = false;
      return;
    }
    try {
      await supabase.auth.signOut();
    } catch (e) {
      debugPrint('signOut Error: $e');
    }
  }

  Future<User?> getUserById(String id) async {
    if (_isDemoMode) return _demo.getUserById(id);
    try {
      final data = await supabase
          .from('profiles')
          .select()
          .eq('id', id)
          .maybeSingle();

      if (data != null) {
        return User.fromMap(data);
      }
      return null;
    } catch (e) {
      debugPrint('getUserById Error: $e');
      return null;
    }
  }

  Future<void> _upsertProfile(User user) async {
    try {
      await supabase.from('profiles').upsert(user.toSupabaseMap());
    } catch (e) {
      debugPrint('upsertProfile Error: $e');
    }
  }

  Future<List<User>> getAllUsers() async {
    if (_isDemoMode) return _demo.getAllUsers();
    try {
      final response = await supabase
          .from('profiles')
          .select()
          .order('full_name', ascending: true);

      return (response as List)
          .map((item) => User.fromMap(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('getAllUsers Error: $e');
      return [];
    }
  }

  Future<List<User>> getOfficers() async {
    if (_isDemoMode) return _demo.getOfficers();
    try {
      final response = await supabase
          .from('profiles')
          .select()
          .eq('role', 'OFFICER')
          .order('full_name', ascending: true);

      return (response as List)
          .map((item) => User.fromMap(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('getOfficers Error: $e');
      return [];
    }
  }

  Future<int> getOfficerCount() async => getUserCountByRole('OFFICER');

  Future<int> getUserCountByRole(String role) async {
    if (_isDemoMode) return _demo.getUserCountByRole(role);
    try {
      return await supabase.from('profiles').count().eq('role', role);
    } catch (e) {
      debugPrint('getUserCountByRole Error: $e');
      return 0;
    }
  }

  Future<void> updateUser(User user) async {
    if (user.id == null || user.id!.isEmpty) {
      throw Exception('User ID is required to update a profile.');
    }
    if (_isDemoMode) {
      _demo.updateUser(user);
      _notifyDataChanged();
      return;
    }
    try {
      await supabase
          .from('profiles')
          .update(user.toSupabaseMap())
          .eq('id', user.id!);
      _notifyDataChanged();
    } catch (e) {
      debugPrint('updateUser Error: $e');
      rethrow;
    }
  }

  Future<void> deleteUser(String id) async {
    if (_isDemoMode) {
      _demo.deleteUser(id);
      _notifyDataChanged();
      return;
    }
    try {
      await supabase.from('profiles').delete().eq('id', id);
      _notifyDataChanged();
    } catch (e) {
      debugPrint('deleteUser Error: $e');
      rethrow;
    }
  }

  // ─── INSPECTIONS QUERIES ────────────────────────────────────────────────

  Future<List<SanitationInspection>> getInspections() async {
    if (_isDemoMode) return _demo.getInspections();
    try {
      final response = await supabase
          .from('inspections')
          .select()
          .order('inspection_date_time', ascending: false);

      return (response as List)
          .map((e) => SanitationInspection.fromMap(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('getInspections Error: $e');
      return [];
    }
  }

  Future<List<SanitationInspection>> getInspectionsByOfficer(String officerId) async {
    if (_isDemoMode) return _demo.getInspectionsByOfficer(officerId);
    try {
      final response = await supabase
          .from('inspections')
          .select()
          .eq('inspector_id', officerId)
          .order('inspection_date_time', ascending: false);

      return (response as List)
          .map((e) => SanitationInspection.fromMap(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('getInspectionsByOfficer Error: $e');
      return [];
    }
  }

  Future<int> getInspectionCountByOfficer(String officerId) async {
    if (_isDemoMode) return _demo.getInspectionsByOfficer(officerId).length;
    try {
      return await supabase
          .from('inspections')
          .count()
          .eq('inspector_id', officerId);
    } catch (e) {
      debugPrint('getInspectionCountByOfficer Error: $e');
      return 0;
    }
  }

  Future<int> getCompletedInspectionCount(String officerId) async {
    if (_isDemoMode) {
      return _demo
          .getInspectionsByOfficer(officerId)
          .where((i) => i.status == 'COMPLETED')
          .length;
    }
    try {
      return await supabase
          .from('inspections')
          .count()
          .eq('inspector_id', officerId)
          .eq('status', 'COMPLETED');
    } catch (e) {
      debugPrint('getCompletedInspectionCount Error: $e');
      return 0;
    }
  }

  Future<int> getPendingInspectionCount(String officerId) async {
    if (_isDemoMode) {
      return _demo
          .getInspectionsByOfficer(officerId)
          .where((i) => i.status == 'PLANNED' || i.status == 'IN_PROGRESS')
          .length;
    }
    try {
      final planned = await supabase
          .from('inspections')
          .count()
          .eq('inspector_id', officerId)
          .eq('status', 'PLANNED');
      final inProgress = await supabase
          .from('inspections')
          .count()
          .eq('inspector_id', officerId)
          .eq('status', 'IN_PROGRESS');
      return planned + inProgress;
    } catch (e) {
      debugPrint('getPendingInspectionCount Error: $e');
      return 0;
    }
  }

  Future<int> getTotalInspectionCount() async {
    if (_isDemoMode) return _demo.getInspections().length;
    try {
      return await supabase.from('inspections').count();
    } catch (e) {
      debugPrint('getTotalInspectionCount Error: $e');
      return 0;
    }
  }

  Future<void> assignInspection(String inspectionId, String officerId) async {
    if (_isDemoMode) {
      _demo.assignInspection(inspectionId, officerId);
      _notifyDataChanged();
      return;
    }
    try {
      await supabase.from('inspections').update({
        'inspector_id': officerId,
        'status': 'PLANNED',
      }).eq('id', inspectionId);
      _notifyDataChanged();
    } catch (e) {
      debugPrint('assignInspection Error: $e');
      rethrow;
    }
  }

  Future<List<SanitationInspection>> getInspectionsByDateRange(
    DateTime start,
    DateTime end,
  ) async {
    if (_isDemoMode) return _demo.getInspectionsByDateRange(start, end);
    try {
      final startBound = DateTime(start.year, start.month, start.day);
      final endBound = DateTime(end.year, end.month, end.day, 23, 59, 59, 999);
      final response = await supabase
          .from('inspections')
          .select()
          .gte('inspection_date_time', startBound.toIso8601String())
          .lte('inspection_date_time', endBound.toIso8601String())
          .order('inspection_date_time', ascending: false);

      return (response as List)
          .map((e) => SanitationInspection.fromMap(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('getInspectionsByDateRange Error: $e');
      return [];
    }
  }

  Future<SanitationInspection> insertInspection(SanitationInspection inspection) async {
    if (_isDemoMode) {
      final created = _demo.insertInspection(inspection);
      _notifyDataChanged();
      return created;
    }
    try {
      final inserted = await supabase
          .from('inspections')
          .insert(inspection.toSupabaseMap())
          .select()
          .single();
      _notifyDataChanged();
      return SanitationInspection.fromMap(inserted);
    } catch (e) {
      debugPrint('insertInspection Error: $e');
      rethrow;
    }
  }

  Future<void> updateInspection(SanitationInspection inspection) async {
    if (inspection.id == null || inspection.id!.isEmpty) {
      throw Exception('Inspection ID is required to update an inspection.');
    }
    if (_isDemoMode) {
      _demo.updateInspection(inspection);
      _notifyDataChanged();
      return;
    }
    try {
      await supabase
          .from('inspections')
          .update(inspection.toSupabaseMap())
          .eq('id', inspection.id!);
      _notifyDataChanged();
    } catch (e) {
      debugPrint('updateInspection Error: $e');
      rethrow;
    }
  }

  Future<void> updateInspectionStatus(String inspectionId, String status) async {
    if (_isDemoMode) {
      _demo.updateInspectionStatus(inspectionId, status);
      _notifyDataChanged();
      return;
    }
    try {
      await supabase
          .from('inspections')
          .update({'status': status})
          .eq('id', inspectionId);
      _notifyDataChanged();
    } catch (e) {
      debugPrint('updateInspectionStatus Error: $e');
      rethrow;
    }
  }

  // ─── OFFENCE / CASE QUERIES ─────────────────────────────────────────────

  Future<List<Offence>> getAllOffences() async {
    if (_isDemoMode) return _demo.getAllOffences();
    try {
      final response = await supabase
          .from('offences')
          .select()
          .order('incident_date_time', ascending: false);

      return (response as List)
          .map((e) => Offence.fromMap(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('getAllOffences Error: $e');
      return [];
    }
  }

  Future<List<Offence>> getOffencesByOfficer(String officerId) async {
    if (_isDemoMode) return _demo.getOffencesByOfficer(officerId);
    try {
      final response = await supabase
          .from('offences')
          .select()
          .eq('reported_by', officerId)
          .order('incident_date_time', ascending: false);

      return (response as List)
          .map((e) => Offence.fromMap(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('getOffencesByOfficer Error: $e');
      return [];
    }
  }

  Future<int> getOffenceCountByOfficer(String officerId) async {
    if (_isDemoMode) return _demo.getOffencesByOfficer(officerId).length;
    try {
      return await supabase
          .from('offences')
          .count()
          .eq('reported_by', officerId);
    } catch (e) {
      debugPrint('getOffenceCountByOfficer Error: $e');
      return 0;
    }
  }

  Future<int> getOffenceCountByStatus(String status) async {
    if (_isDemoMode) {
      return _demo.getAllOffences().where((o) => o.status == status).length;
    }
    try {
      return await supabase.from('offences').count().eq('status', status);
    } catch (e) {
      debugPrint('getOffenceCountByStatus Error: $e');
      return 0;
    }
  }

  Future<int> getTotalOffenceCount() async {
    if (_isDemoMode) return _demo.getAllOffences().length;
    try {
      return await supabase.from('offences').count();
    } catch (e) {
      debugPrint('getTotalOffenceCount Error: $e');
      return 0;
    }
  }

  Future<int> getCasesThisWeek() async {
    if (_isDemoMode) return _demo.getCasesThisWeek();
    try {
      final weekAgo = DateTime.now().subtract(const Duration(days: 7));
      return await supabase
          .from('offences')
          .count()
          .gte('incident_date_time', weekAgo.toIso8601String());
    } catch (e) {
      debugPrint('getCasesThisWeek Error: $e');
      return 0;
    }
  }

  Future<List<Offence>> getOffencesByDateRange(
    DateTime start,
    DateTime end,
  ) async {
    if (_isDemoMode) return _demo.getOffencesByDateRange(start, end);
    try {
      final startBound = DateTime(start.year, start.month, start.day);
      final endBound = DateTime(end.year, end.month, end.day, 23, 59, 59, 999);
      final response = await supabase
          .from('offences')
          .select()
          .gte('incident_date_time', startBound.toIso8601String())
          .lte('incident_date_time', endBound.toIso8601String())
          .order('incident_date_time', ascending: false);

      return (response as List)
          .map((e) => Offence.fromMap(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('getOffencesByDateRange Error: $e');
      return [];
    }
  }

  Future<Offence> insertOffence(Offence offence) async {
    if (_isDemoMode) {
      final created = _demo.insertOffence(offence);
      _notifyDataChanged();
      return created;
    }
    try {
      final inserted = await supabase
          .from('offences')
          .insert(offence.toSupabaseMap())
          .select()
          .single();
      _notifyDataChanged();
      return Offence.fromMap(inserted);
    } catch (e) {
      debugPrint('insertOffence Error: $e');
      rethrow;
    }
  }

  Future<void> updateOffenceStatus(String caseId, String status) async {
    if (_isDemoMode) {
      _demo.updateOffenceStatus(caseId, status);
      _notifyDataChanged();
      return;
    }
    try {
      await supabase
          .from('offences')
          .update({'status': status})
          .eq('id', caseId);
      _notifyDataChanged();
    } catch (e) {
      debugPrint('updateOffenceStatus Error: $e');
      rethrow;
    }
  }

  // ─── NOTIFICATION QUERIES ──────────────────────────────────────────────

  Future<void> insertNotification(AppNotification notification) async {
    if (_isDemoMode) {
      _demo.insertNotification(notification);
      _notifyDataChanged();
      return;
    }
    try {
      await supabase.from('notifications').insert(notification.toSupabaseMap());
      _notifyDataChanged();
    } catch (e) {
      debugPrint('insertNotification Error: $e');
    }
  }

  Future<List<AppNotification>> getNotificationsForUser(
    String? userId, {
    int limit = 50,
  }) async {
    if (_isDemoMode) {
      return _demo.getNotificationsForUser(userId, limit: limit);
    }
    try {
      final filter = userId != null && userId.isNotEmpty
          ? 'for_user_id.eq.$userId,for_user_id.is.null'
          : 'for_user_id.is.null';

      final response = await supabase
          .from('notifications')
          .select()
          .or(filter)
          .order('created_at', ascending: false)
          .limit(limit);

      return (response as List)
          .map((e) => AppNotification.fromMap(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('getNotificationsForUser Error: $e');
      return [];
    }
  }

  Future<int> getUnreadNotificationCount(String? userId) async {
    if (_isDemoMode) {
      return _demo.getUnreadNotificationCount(userId);
    }
    try {
      final filter = userId != null && userId.isNotEmpty
          ? 'for_user_id.eq.$userId,for_user_id.is.null'
          : 'for_user_id.is.null';

      return await supabase
          .from('notifications')
          .count()
          .or(filter)
          .eq('is_read', false);
    } catch (e) {
      debugPrint('getUnreadNotificationCount Error: $e');
      return 0;
    }
  }

  Future<void> markNotificationAsRead(String notificationId) async {
    if (_isDemoMode) {
      _demo.markNotificationAsRead(notificationId);
      _notifyDataChanged();
      return;
    }
    try {
      await supabase
          .from('notifications')
          .update({'is_read': true})
          .eq('id', notificationId);
      _notifyDataChanged();
    } catch (e) {
      debugPrint('markNotificationAsRead Error: $e');
    }
  }

  Future<void> markAllNotificationsAsRead(String? userId) async {
    if (_isDemoMode) {
      _demo.markAllNotificationsAsRead(userId);
      _notifyDataChanged();
      return;
    }
    try {
      if (userId != null && userId.isNotEmpty) {
        await supabase
            .from('notifications')
            .update({'is_read': true})
            .or('for_user_id.eq.$userId,for_user_id.is.null')
            .eq('is_read', false);
        _notifyDataChanged();
      }
    } catch (e) {
      debugPrint('markAllNotificationsAsRead Error: $e');
    }
  }

  Future<void> notifyUser(
    String userId,
    String title,
    String message,
    String type, {
    String? relatedId,
  }) async {
    await insertNotification(AppNotification(
      title: title,
      message: message,
      type: type,
      relatedId: relatedId,
      forUserId: userId,
    ));
  }

  Future<void> notifyAllSupervisors(
    String title,
    String message,
    String type, {
    String? relatedId,
  }) async {
    if (_isDemoMode) {
      _demo.notifyAllSupervisors(title, message, type, relatedId: relatedId);
      _notifyDataChanged();
      return;
    }
    try {
      final supervisors = await supabase
          .from('profiles')
          .select('id')
          .or('role.eq.SUPERVISOR,role.eq.ADMIN');

      for (final sup in supervisors) {
        final supId = sup['id']?.toString();
        if (supId != null) {
          await insertNotification(AppNotification(
            title: title,
            message: message,
            type: type,
            relatedId: relatedId,
            forUserId: supId,
          ));
        }
      }
    } catch (e) {
      debugPrint('notifyAllSupervisors Error: $e');
    }
  }

  // ─── ISSUES / SUPPORT TICKETS ───────────────────────────────────────────

  Future<Issue> insertIssue(Issue issue) async {
    if (_isDemoMode) {
      final created = _demo.insertIssue(issue);
      _notifyDataChanged();
      return created;
    }
    try {
      final inserted = await supabase
          .from('issues')
          .insert(issue.toSupabaseMap())
          .select()
          .single();
      _notifyDataChanged();
      return Issue.fromMap(inserted);
    } catch (e) {
      debugPrint('insertIssue Error: $e');
      rethrow;
    }
  }

  String _emailPrefix(String email) {
    return email.contains('@') ? email.split('@').first : email;
  }
}
