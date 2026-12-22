import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../services/database_helper.dart';

class UserProvider extends ChangeNotifier {
  User? _currentUser;

  User? get currentUser => _currentUser;
  bool get isDemoMode => DatabaseHelper.instance.isDemoMode;

  void setUser(User user) {
    _currentUser = user;
    notifyListeners();
  }

  void updateCurrentUser(User user) {
    _currentUser = user;
    notifyListeners();
  }

  /// Toggles seamlessly between the Demo Officer and Demo Supervisor accounts.
  Future<void> switchDemoRole() async {
    if (!isDemoMode || _currentUser == null) return;
    final nextRole = (_currentUser!.role == UserRole.SUPERVISOR ||
            _currentUser!.role == UserRole.ADMIN)
        ? UserRole.OFFICER
        : UserRole.SUPERVISOR;
    _currentUser = await DatabaseHelper.instance.loginAsDemo(nextRole);
    notifyListeners();
  }

  Future<void> logout() async {
    await DatabaseHelper.instance.signOut();
    _currentUser = null;
    notifyListeners();
  }
}

class SettingsProvider extends ChangeNotifier {
  static const String _themeModeKey = 'sanitrack_theme_mode';
  static const String _notificationsKey = 'sanitrack_notifications_enabled';

  ThemeMode _themeMode = ThemeMode.light;
  bool _notificationsEnabled = true;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  bool get notificationsEnabled => _notificationsEnabled;

  SettingsProvider() {
    loadPreferences();
  }

  Future<void> loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedTheme = prefs.getString(_themeModeKey);
      if (savedTheme == 'dark') {
        _themeMode = ThemeMode.dark;
      } else if (savedTheme == 'system') {
        _themeMode = ThemeMode.system;
      } else {
        _themeMode = ThemeMode.light;
      }
      _notificationsEnabled = prefs.getBool(_notificationsKey) ?? true;
      notifyListeners();
    } catch (e) {
      debugPrint('SettingsProvider loadPreferences error: $e');
    }
  }

  Future<void> toggleDarkMode(bool enabled) async {
    _themeMode = enabled ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_themeModeKey, enabled ? 'dark' : 'light');
    } catch (e) {
      debugPrint('SettingsProvider toggleDarkMode error: $e');
    }
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    _notificationsEnabled = enabled;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_notificationsKey, enabled);
    } catch (e) {
      debugPrint('SettingsProvider setNotificationsEnabled error: $e');
    }
  }
}
