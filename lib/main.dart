import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;
import 'models/user_model.dart';
import 'providers/app_providers.dart';
import 'screens/login_screen.dart';
import 'screens/officer_dashboard_screen.dart';
import 'screens/supervisor_dashboard_screen.dart';
import 'services/database_helper.dart';
import 'theme/app_theme.dart';

export 'providers/app_providers.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Supabase.initialize(
      url: 'https://vnmpbhpchextpjztnzpa.supabase.co',
      publishableKey:
          'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InZubXBiaHBjaGV4dHBqenRuenBhIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODUxNTI4MTcsImV4cCI6MjEwMDcyODgxN30.yfytdPXCGfpXJ_5Q1bt0Qj8q3egLpx3koLHr64ivYOo',
    );
  } catch (e) {
    debugPrint('Supabase initialization skipped (offline or unavailable): $e');
  }

  runApp(const SaniTrackApp());
}

class SaniTrackApp extends StatelessWidget {
  const SaniTrackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, _) {
          return MaterialApp(
            title: 'SaniTrack',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: settings.themeMode,
            home: const AuthGate(),
          );
        },
      ),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkCurrentSession();
  }

  Future<void> _checkCurrentSession() async {
    try {
      final session = Supabase.instance.client.auth.currentSession;
      if (session != null && session.user.id.isNotEmpty) {
        final user = await DatabaseHelper.instance.getCurrentUserProfile();
        if (mounted && user != null) {
          Provider.of<UserProvider>(context, listen: false).setUser(user);
        }
      }
    } catch (e) {
      debugPrint('AuthGate session check error: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<UserProvider>(context).currentUser;

    if (_isLoading && user == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.shield_outlined,
                  size: 42,
                  color: AppTheme.primaryColor,
                ),
              ),
              const SizedBox(height: 18),
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppTheme.primaryColor,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (user == null) {
      return const LoginScreen();
    }

    if (user.role == UserRole.SUPERVISOR || user.role == UserRole.ADMIN) {
      return const SupervisorDashboardScreen(key: ValueKey('supervisor-dashboard'));
    } else {
      return const OfficerDashboardScreen(key: ValueKey('officer-dashboard'));
    }
  }
}
