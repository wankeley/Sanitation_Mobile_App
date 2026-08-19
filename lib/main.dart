import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;
import 'theme/app_theme.dart';
import 'models/user_model.dart';
import 'screens/login_screen.dart';
import 'screens/officer_dashboard_screen.dart';
import 'screens/supervisor_dashboard_screen.dart';
import 'services/database_helper.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Supabase.initialize(
    url: 'https://vnmpbhpchextpjztnzpa.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InZubXBiaHBjaGV4dHBqenRuenBhIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODUxNTI4MTcsImV4cCI6MjEwMDcyODgxN30.yfytdPXCGfpXJ_5Q1bt0Qj8q3egLpx3koLHr64ivYOo',
  );

  runApp(const SaniTrackApp());
}

class SaniTrackApp extends StatelessWidget {
  const SaniTrackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => UserProvider()),
      ],
      child: MaterialApp(
        title: 'SaniTrack',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.light,
        home: const AuthGate(),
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
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(
            color: AppTheme.primaryColor,
          ),
        ),
      );
    }

    final user = Provider.of<UserProvider>(context).currentUser;
    if (user == null) {
      return const LoginScreen();
    }

    if (user.role == UserRole.SUPERVISOR || user.role == UserRole.ADMIN) {
      return const SupervisorDashboardScreen();
    } else {
      return const OfficerDashboardScreen();
    }
  }
}

class UserProvider extends ChangeNotifier {
  User? _currentUser;

  User? get currentUser => _currentUser;

  void setUser(User user) {
    _currentUser = user;
    notifyListeners();
  }
  
  void logout() async {
    await DatabaseHelper.instance.signOut();
    _currentUser = null;
    notifyListeners();
  }
}
