import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sanitrack/main.dart';
import 'package:sanitrack/models/inspection_model.dart';
import 'package:sanitrack/models/issue_model.dart';
import 'package:sanitrack/models/offence_model.dart';
import 'package:sanitrack/models/user_model.dart';
import 'package:sanitrack/screens/officer_dashboard_screen.dart';
import 'package:sanitrack/screens/supervisor_dashboard_screen.dart';
import 'package:sanitrack/services/database_helper.dart';
import 'package:sanitrack/services/demo_data_service.dart';
import 'package:sanitrack/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    DemoDataService.instance.reset();
    DatabaseHelper.instance.setDemoMode(false);
  });

  group('DemoDataService & DatabaseHelper (Demo Mode)', () {
    test('loginAsDemo activates demo mode and returns expected users', () async {
      final officer = await DatabaseHelper.instance.loginAsDemo(UserRole.OFFICER);
      expect(DatabaseHelper.instance.isDemoMode, isTrue);
      expect(officer.email, DemoDataService.demoOfficerEmail);
      expect(officer.role, UserRole.OFFICER);

      final supervisor = await DatabaseHelper.instance.loginAsDemo(UserRole.SUPERVISOR);
      expect(supervisor.email, DemoDataService.demoSupervisorEmail);
      expect(supervisor.role, UserRole.SUPERVISOR);
    });

    test('login with demo credentials enters demo mode cleanly', () async {
      final user = await DatabaseHelper.instance.login(
        DemoDataService.demoOfficerEmail,
        DemoDataService.demoOfficerPassword,
      );
      expect(user, isNotNull);
      expect(DatabaseHelper.instance.isDemoMode, isTrue);
      expect(user!.id, DemoDataService.demoOfficerId);
    });

    test('supports full inspection lifecycle in demo mode', () async {
      await DatabaseHelper.instance.loginAsDemo(UserRole.OFFICER);
      final initialCount = await DatabaseHelper.instance.getTotalInspectionCount();

      final created = await DatabaseHelper.instance.insertInspection(
        SanitationInspection(
          premisesName: 'Test Market Stall',
          address: 'Test Street, Accra',
          latitude: 5.56,
          longitude: -0.20,
          inspectionDateTime: DateTime.now(),
          findings: 'Planned inspection',
          photoPaths: const [],
          inspectorId: DemoDataService.demoOfficerId,
          status: 'PLANNED',
        ),
      );
      expect(created.id, isNotNull);
      expect(await DatabaseHelper.instance.getTotalInspectionCount(), initialCount + 1);

      await DatabaseHelper.instance.updateInspectionStatus(created.id!, 'IN_PROGRESS');
      final afterStart = await DatabaseHelper.instance.getInspectionsByOfficer(
        DemoDataService.demoOfficerId,
      );
      expect(afterStart.firstWhere((i) => i.id == created.id).status, 'IN_PROGRESS');

      await DatabaseHelper.instance.updateInspection(
        created.copyWith(status: 'COMPLETED', findings: 'Satisfactory'),
      );
      final afterComplete = await DatabaseHelper.instance.getInspectionsByOfficer(
        DemoDataService.demoOfficerId,
      );
      expect(afterComplete.firstWhere((i) => i.id == created.id).status, 'COMPLETED');
    });

    test('supports offence creation, status update, and notifications', () async {
      await DatabaseHelper.instance.loginAsDemo(UserRole.OFFICER);
      final offence = await DatabaseHelper.instance.insertOffence(
        Offence(
          violatorName: 'Demo Violator',
          description: 'Improper commercial refuse disposal beside gutter.',
          incidentDateTime: DateTime.now(),
          latitude: 5.55,
          longitude: -0.21,
          reportedBy: DemoDataService.demoOfficerId,
        ),
      );
      expect(offence.id, isNotNull);
      expect(offence.status, 'PENDING');

      await DatabaseHelper.instance.updateOffenceStatus(offence.id!, 'APPROVED');
      final updatedList = await DatabaseHelper.instance.getOffencesByOfficer(
        DemoDataService.demoOfficerId,
      );
      expect(updatedList.firstWhere((o) => o.id == offence.id).status, 'APPROVED');

      final unreadBefore = await DatabaseHelper.instance.getUnreadNotificationCount(
        DemoDataService.demoOfficerId,
      );
      expect(unreadBefore, greaterThan(0));
      await DatabaseHelper.instance.markAllNotificationsAsRead(DemoDataService.demoOfficerId);
      final unreadAfter = await DatabaseHelper.instance.getUnreadNotificationCount(
        DemoDataService.demoOfficerId,
      );
      expect(unreadAfter, 0);
    });

    test('supports team member CRUD and support ticket submission', () async {
      await DatabaseHelper.instance.loginAsDemo(UserRole.SUPERVISOR);
      final initialOfficers = await DatabaseHelper.instance.getOfficerCount();

      final added = await DatabaseHelper.instance.createUser(
        User(
          fullName: 'Esi Owusu',
          email: 'esi.owusu@sanitrack.com',
          phoneNumber: '+233 24 111 2222',
          role: UserRole.OFFICER,
          patrolArea: 'Tema Harbour',
        ),
      );
      expect(await DatabaseHelper.instance.getOfficerCount(), initialOfficers + 1);

      await DatabaseHelper.instance.updateUser(added.copyWith(patrolArea: 'Spintex Corridor'));
      final fetched = await DatabaseHelper.instance.getUserById(added.id!);
      expect(fetched?.patrolArea, 'Spintex Corridor');

      await DatabaseHelper.instance.deleteUser(added.id!);
      expect(await DatabaseHelper.instance.getOfficerCount(), initialOfficers);

      final issue = await DatabaseHelper.instance.insertIssue(
        Issue(
          title: 'Test Ticket',
          description: 'Need help updating shift area.',
          updatedAt: DateTime.now(),
        ),
      );
      expect(issue.id, isNotNull);
    });
  });

  group('SettingsProvider', () {
    test('persists dark mode and notification preferences', () async {
      final settings = SettingsProvider();
      await settings.toggleDarkMode(true);
      await settings.setNotificationsEnabled(false);

      expect(settings.isDarkMode, isTrue);
      expect(settings.themeMode, ThemeMode.dark);
      expect(settings.notificationsEnabled, isFalse);

      final reloaded = SettingsProvider();
      await reloaded.loadPreferences();
      expect(reloaded.isDarkMode, isTrue);
      expect(reloaded.notificationsEnabled, isFalse);
    });
  });

  group('Login & Role Switching Widget Tests', () {
    testWidgets('renders demo buttons and switches between Officer and Supervisor', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final userProvider = UserProvider();
      final settingsProvider = SettingsProvider();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: userProvider),
            ChangeNotifierProvider.value(value: settingsProvider),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            home: const AuthGate(),
          ),
        ),
      );

      // Let AuthGate finish initial check & animations settle.
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('demo_officer_button')), findsOneWidget);
      expect(find.byKey(const Key('demo_supervisor_button')), findsOneWidget);

      // Enter Demo Officer mode.
      await tester.ensureVisible(find.byKey(const Key('demo_officer_button')));
      await tester.tap(find.byKey(const Key('demo_officer_button')));
      await tester.pumpAndSettle();

      expect(find.byType(OfficerDashboardScreen), findsOneWidget);
      expect(find.text('Switch to Supervisor'), findsOneWidget);

      // Switch to Demo Supervisor mode from the banner.
      await tester.tap(find.text('Switch to Supervisor'));
      await tester.pumpAndSettle();

      expect(find.byType(SupervisorDashboardScreen), findsOneWidget);
      expect(find.text('Switch to Officer'), findsOneWidget);
    });
  });
}
