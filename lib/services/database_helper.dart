import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;
import '../models/user_model.dart';
import '../models/inspection_model.dart';
import '../models/offence_model.dart';
import '../models/app_notification_model.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();

  DatabaseHelper._init();

  SupabaseClient get supabase => Supabase.instance.client;

  // ─── AUTH & PROFILE OPERATIONS ──────────────────────────────────────────

  /// Sign in user with Supabase Auth and retrieve profile
  Future<User?> login(String email, String password) async {
    try {
      final response = await supabase.auth.signInWithPassword(
        email: email.trim(),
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
        fullName: meta['full_name'] ?? SPLIT_EMAIL(email),
        email: email,
        phoneNumber: meta['phone_number'],
        role: UserRole.values.firstWhere(
          (e) => e.name.toUpperCase() == roleStr.toString().toUpperCase(),
          orElse: () => UserRole.OFFICER,
        ),
        patrolArea: meta['patrol_area'],
      );

      // Ensure profile exists in profiles table
      await _upsertProfile(newUser);
      return newUser;
    } on AuthException catch (e) {
      debugPrint('Supabase Auth Error: ${e.message}');
      throw e.message;
    } catch (e) {
      debugPrint('Login Error: $e');
      rethrow;
    }
  }

  /// Register a new user with Supabase Auth & create profile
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
      return newUser;
    } catch (e) {
      debugPrint('SignUp Error: $e');
      rethrow;
    }
  }

  /// Create User wrapper matching legacy signature
  Future<int> createUser(User user) async {
    try {
      if (user.password != null && user.password!.isNotEmpty) {
        await signUp(
          fullName: user.fullName,
          email: user.email,
          password: user.password!,
          role: user.role,
          phoneNumber: user.phoneNumber,
          patrolArea: user.patrolArea,
        );
      } else {
        await _upsertProfile(user);
      }
      return 1;
    } catch (e) {
      debugPrint('createUser Error: $e');
      return 0;
    }
  }

  /// Get current user profile from active Supabase session
  Future<User?> getCurrentUserProfile() async {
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
    await supabase.auth.signOut();
  }

  Future<User?> getUserById(String id) async {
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
      final map = user.toSupabaseMap();
      await supabase.from('profiles').upsert(map);
    } catch (e) {
      debugPrint('upsertProfile Error: $e');
    }
  }

  Future<List<User>> getAllUsers() async {
    try {
      final response = await supabase
          .from('profiles')
          .select()
          .order('full_name', ascending: true);

      final list = (response as List)
          .map((item) => User.fromMap(item as Map<String, dynamic>))
          .toList();
      return list;
    } catch (e) {
      debugPrint('getAllUsers Error: $e');
      return [];
    }
  }

  Future<List<User>> getOfficers() async {
    try {
      final response = await supabase
          .from('profiles')
          .select()
          .eq('role', 'OFFICER')
          .order('full_name', ascending: true);

      final list = (response as List)
          .map((item) => User.fromMap(item as Map<String, dynamic>))
          .toList();
      return list;
    } catch (e) {
      debugPrint('getOfficers Error: $e');
      return [];
    }
  }

  Future<int> getOfficerCount() async {
    return await getUserCountByRole('OFFICER');
  }

  Future<int> getUserCountByRole(String role) async {
    try {
      final count = await supabase
          .from('profiles')
          .count()
          .eq('role', role);
      return count;
    } catch (e) {
      debugPrint('getUserCountByRole Error: $e');
      return 0;
    }
  }

  Future<int> updateUser(User user) async {
    try {
      if (user.id == null) return 0;
      await supabase
          .from('profiles')
          .update(user.toSupabaseMap())
          .eq('id', user.id!);
      return 1;
    } catch (e) {
      debugPrint('updateUser Error: $e');
      return 0;
    }
  }

  Future<int> deleteUser(dynamic id) async {
    try {
      await supabase.from('profiles').delete().eq('id', id.toString());
      return 1;
    } catch (e) {
      debugPrint('deleteUser Error: $e');
      return 0;
    }
  }

  // ─── INSPECTIONS QUERIES ────────────────────────────────────────────────

  Future<List<SanitationInspection>> getInspections() async {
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

  Future<List<SanitationInspection>> getInspectionsByOfficer(dynamic officerId) async {
    try {
      final response = await supabase
          .from('inspections')
          .select()
          .eq('inspector_id', officerId.toString())
          .order('inspection_date_time', ascending: false);

      return (response as List)
          .map((e) => SanitationInspection.fromMap(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('getInspectionsByOfficer Error: $e');
      return [];
    }
  }

  Future<int> getInspectionCountByOfficer(dynamic officerId) async {
    try {
      final count = await supabase
          .from('inspections')
          .count()
          .eq('inspector_id', officerId.toString());
      return count;
    } catch (e) {
      debugPrint('getInspectionCountByOfficer Error: $e');
      return 0;
    }
  }

  Future<int> getCompletedInspectionCount(dynamic officerId) async {
    try {
      final count = await supabase
          .from('inspections')
          .count()
          .eq('inspector_id', officerId.toString())
          .eq('status', 'COMPLETED');
      return count;
    } catch (e) {
      debugPrint('getCompletedInspectionCount Error: $e');
      return 0;
    }
  }

  Future<int> getPendingInspectionCount(dynamic officerId) async {
    try {
      final count = await supabase
          .from('inspections')
          .count()
          .eq('inspector_id', officerId.toString())
          .eq('status', 'PLANNED');
      return count;
    } catch (e) {
      debugPrint('getPendingInspectionCount Error: $e');
      return 0;
    }
  }

  Future<int> getTotalInspectionCount() async {
    try {
      final count = await supabase.from('inspections').count();
      return count;
    } catch (e) {
      debugPrint('getTotalInspectionCount Error: $e');
      return 0;
    }
  }

  Future<int> assignInspection(dynamic inspectionId, dynamic officerId) async {
    try {
      await supabase.from('inspections').update({
        'inspector_id': officerId.toString(),
        'status': 'PLANNED',
      }).eq('id', inspectionId.toString());
      return 1;
    } catch (e) {
      debugPrint('assignInspection Error: $e');
      return 0;
    }
  }

  Future<List<SanitationInspection>> getInspectionsByDateRange(DateTime start, DateTime end) async {
    try {
      final response = await supabase
          .from('inspections')
          .select()
          .gte('inspection_date_time', start.toIso8601String())
          .lte('inspection_date_time', end.toIso8601String())
          .order('inspection_date_time', ascending: false);

      return (response as List)
          .map((e) => SanitationInspection.fromMap(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('getInspectionsByDateRange Error: $e');
      return [];
    }
  }

  Future<int> insertInspection(SanitationInspection inspection) async {
    try {
      await supabase.from('inspections').insert(inspection.toSupabaseMap());
      return 1;
    } catch (e) {
      debugPrint('insertInspection Error: $e');
      return 0;
    }
  }

  // ─── OFFENCE / CASE QUERIES ─────────────────────────────────────────────

  Future<List<Offence>> getAllOffences() async {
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

  Future<List<Offence>> getOffencesByOfficer(dynamic officerId) async {
    try {
      final response = await supabase
          .from('offences')
          .select()
          .eq('reported_by', officerId.toString())
          .order('incident_date_time', ascending: false);

      return (response as List)
          .map((e) => Offence.fromMap(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('getOffencesByOfficer Error: $e');
      return [];
    }
  }

  Future<int> getOffenceCountByOfficer(dynamic officerId) async {
    try {
      final count = await supabase
          .from('offences')
          .count()
          .eq('reported_by', officerId.toString());
      return count;
    } catch (e) {
      debugPrint('getOffenceCountByOfficer Error: $e');
      return 0;
    }
  }

  Future<int> getOffenceCountByStatus(String status) async {
    try {
      final count = await supabase
          .from('offences')
          .count()
          .eq('status', status);
      return count;
    } catch (e) {
      debugPrint('getOffenceCountByStatus Error: $e');
      return 0;
    }
  }

  Future<int> getTotalOffenceCount() async {
    try {
      final count = await supabase.from('offences').count();
      return count;
    } catch (e) {
      debugPrint('getTotalOffenceCount Error: $e');
      return 0;
    }
  }

  Future<int> getCasesThisWeek() async {
    try {
      final weekAgo = DateTime.now().subtract(const Duration(days: 7));
      final count = await supabase
          .from('offences')
          .count()
          .gte('incident_date_time', weekAgo.toIso8601String());
      return count;
    } catch (e) {
      debugPrint('getCasesThisWeek Error: $e');
      return 0;
    }
  }

  Future<List<Offence>> getOffencesByDateRange(DateTime start, DateTime end) async {
    try {
      final response = await supabase
          .from('offences')
          .select()
          .gte('incident_date_time', start.toIso8601String())
          .lte('incident_date_time', end.toIso8601String())
          .order('incident_date_time', ascending: false);

      return (response as List)
          .map((e) => Offence.fromMap(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('getOffencesByDateRange Error: $e');
      return [];
    }
  }

  Future<int> insertOffence(Offence offence) async {
    try {
      await supabase.from('offences').insert(offence.toSupabaseMap());
      return 1;
    } catch (e) {
      debugPrint('insertOffence Error: $e');
      return 0;
    }
  }

  Future<int> updateOffenceStatus(dynamic caseId, String status) async {
    try {
      await supabase.from('offences').update({'status': status}).eq('id', caseId.toString());
      return 1;
    } catch (e) {
      debugPrint('updateOffenceStatus Error: $e');
      return 0;
    }
  }

  // ─── NOTIFICATION QUERIES ──────────────────────────────────────────────

  Future<int> insertNotification(AppNotification notification) async {
    try {
      await supabase.from('notifications').insert(notification.toSupabaseMap());
      return 1;
    } catch (e) {
      debugPrint('insertNotification Error: $e');
      return 0;
    }
  }

  Future<List<AppNotification>> getNotificationsForUser(dynamic userId, {int limit = 50}) async {
    try {
      final userIdStr = userId?.toString();
      final filter = userIdStr != null ? 'for_user_id.eq.$userIdStr,for_user_id.is.null' : 'for_user_id.is.null';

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

  Future<int> getUnreadNotificationCount(dynamic userId) async {
    try {
      final userIdStr = userId?.toString();
      final filter = userIdStr != null ? 'for_user_id.eq.$userIdStr,for_user_id.is.null' : 'for_user_id.is.null';

      final count = await supabase
          .from('notifications')
          .count()
          .or(filter)
          .eq('is_read', false);
      return count;
    } catch (e) {
      debugPrint('getUnreadNotificationCount Error: $e');
      return 0;
    }
  }

  Future<void> markNotificationAsRead(dynamic notificationId) async {
    try {
      await supabase
          .from('notifications')
          .update({'is_read': true})
          .eq('id', notificationId.toString());
    } catch (e) {
      debugPrint('markNotificationAsRead Error: $e');
    }
  }

  Future<void> markAllNotificationsAsRead(dynamic userId) async {
    try {
      final userIdStr = userId?.toString();
      if (userIdStr != null) {
        await supabase
            .from('notifications')
            .update({'is_read': true})
            .or('for_user_id.eq.$userIdStr,for_user_id.is.null')
            .eq('is_read', false);
      }
    } catch (e) {
      debugPrint('markAllNotificationsAsRead Error: $e');
    }
  }

  Future<void> notifyAllSupervisors(String title, String message, String type, {dynamic relatedId}) async {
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
            relatedId: relatedId?.toString(),
            forUserId: supId,
          ));
        }
      }
    } catch (e) {
      debugPrint('notifyAllSupervisors Error: $e');
    }
  }

  // ─── LEGACY MAP HELPER METHODS FOR COMPATIBILITY ───────────────────────

  Future<int> insert(String table, Map<String, dynamic> data) async {
    try {
      final convertedMap = _convertToSnakeCaseMap(data);
      await supabase.from(table).insert(convertedMap);
      return 1;
    } catch (e) {
      debugPrint('insert ($table) Error: $e');
      return 0;
    }
  }

  Future<List<Map<String, dynamic>>> queryAll(String table) async {
    try {
      final response = await supabase.from(table).select();
      return (response as List).map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (e) {
      debugPrint('queryAll ($table) Error: $e');
      return [];
    }
  }

  Future<int> update(String table, Map<String, dynamic> data, String where, List<dynamic> whereArgs) async {
    try {
      final convertedMap = _convertToSnakeCaseMap(data);
      
      // Basic SQL where parsing (e.g. 'id = ?')
      final column = where.split('=').first.trim().replaceAll('`', '');
      final snakeColumn = _camelToSnake(column);
      final value = whereArgs.isNotEmpty ? whereArgs.first : null;

      if (value != null) {
        await supabase.from(table).update(convertedMap).eq(snakeColumn, value.toString());
        return 1;
      }
      return 0;
    } catch (e) {
      debugPrint('update ($table) Error: $e');
      return 0;
    }
  }

  Map<String, dynamic> _convertToSnakeCaseMap(Map<String, dynamic> original) {
    final Map<String, dynamic> result = {};
    original.forEach((key, value) {
      final snakeKey = _camelToSnake(key);
      result[snakeKey] = value;
    });
    return result;
  }

  String _camelToSnake(String input) {
    return input.replaceAllMapped(
      RegExp(r'(?<=[a-z0-9])[A-Z]'),
      (match) => '_${match.group(0)!.toLowerCase()}',
    );
  }

  String SPLIT_EMAIL(String email) {
    if (email.contains('@')) {
      return email.split('@').first;
    }
    return email;
  }
}
