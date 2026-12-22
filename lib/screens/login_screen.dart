import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/user_model.dart';
import '../providers/app_providers.dart';
import '../services/database_helper.dart';
import '../services/demo_data_service.dart';
import '../theme/app_theme.dart';
import 'registration_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  UserRole? _loadingDemoRole;
  bool _obscurePassword = true;

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final user = await DatabaseHelper.instance.login(
        _emailController.text.trim(),
        _passwordController.text,
      );

      if (user != null && mounted) {
        Provider.of<UserProvider>(context, listen: false).setUser(user);
      } else if (mounted) {
        _showError('Unable to sign in. Please verify your credentials.');
      }
    } catch (e) {
      if (mounted) {
        final raw = e
            .toString()
            .replaceAll('AuthApiException(message: ', '')
            .replaceAll('Exception: ', '')
            .replaceAll(')', '');
        final message = raw.toLowerCase().contains('email not confirmed')
            ? 'Please verify your email address before signing in, or try one of the demo accounts below.'
            : raw;
        _showError(message);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _enterDemo(UserRole role) async {
    setState(() => _loadingDemoRole = role);
    try {
      final demoUser = await DatabaseHelper.instance.loginAsDemo(role);
      if (mounted) {
        Provider.of<UserProvider>(context, listen: false).setUser(demoUser);
      }
    } finally {
      if (mounted) {
        setState(() => _loadingDemoRole = null);
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.errorColor,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final busy = _isLoading || _loadingDemoRole != null;

    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Brand mark
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppTheme.primaryColor.withValues(alpha: 0.35),
                      ),
                    ),
                    child: const Icon(
                      Icons.shield_outlined,
                      size: 44,
                      color: AppTheme.primaryLight,
                    ),
                  ).animate().scale(duration: 360.ms, curve: Curves.easeOut),

                  const SizedBox(height: 18),

                  Text(
                    'SaniTrack',
                    style: GoogleFonts.inter(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -0.6,
                    ),
                  ).animate().fadeIn(delay: 80.ms),

                  const SizedBox(height: 6),

                  Text(
                    'Sanitation Monitoring & Compliance Operations',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 13.5,
                      color: const Color(0xFF94A3B8),
                    ),
                  ).animate().fadeIn(delay: 140.ms),

                  const SizedBox(height: 28),

                  // Sign-in card
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.darkCardColor : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isDark ? AppTheme.darkBorderColor : Colors.transparent,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 24,
                          offset: Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Form(
                      key: _formKey,
                      child: AutofillGroup(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Sign In',
                              style: GoogleFonts.inter(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.primaryText(context),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Access your sanitation workspace',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                color: AppTheme.secondaryText(context),
                              ),
                            ),
                            const SizedBox(height: 20),

                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.email],
                              autocorrect: false,
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                color: AppTheme.primaryText(context),
                              ),
                              decoration: const InputDecoration(
                                labelText: 'Work Email',
                                prefixIcon: Icon(Icons.email_outlined, size: 20),
                                hintText: DemoDataService.demoOfficerEmail,
                              ),
                              validator: (value) {
                                final trimmed = value?.trim() ?? '';
                                if (trimmed.isEmpty) {
                                  return 'Email is required';
                                }
                                if (!trimmed.contains('@') || !trimmed.contains('.')) {
                                  return 'Please enter a valid email address';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),

                            TextFormField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.done,
                              autofillHints: const [AutofillHints.password],
                              onFieldSubmitted: (_) => busy ? null : _login(),
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                color: AppTheme.primaryText(context),
                              ),
                              decoration: InputDecoration(
                                labelText: 'Password',
                                prefixIcon: const Icon(Icons.lock_outline, size: 20),
                                hintText: '••••••••',
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    size: 20,
                                  ),
                                  onPressed: () {
                                    setState(() => _obscurePassword = !_obscurePassword);
                                  },
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Password is required';
                                }
                                if (value.length < 6) {
                                  return 'Password must be at least 6 characters';
                                }
                                return null;
                              },
                            ),

                            const SizedBox(height: 20),

                            SizedBox(
                              height: 48,
                              child: ElevatedButton(
                                onPressed: busy ? null : _login,
                                child: _isLoading
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                        ),
                                      )
                                    : const Text('Sign In'),
                              ),
                            ),

                            const SizedBox(height: 22),

                            // Demo Accounts Divider
                            Row(
                              children: [
                                Expanded(child: Divider(color: AppTheme.border(context))),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 10),
                                  child: Text(
                                    'TRY DEMO ACCOUNTS',
                                    style: GoogleFonts.inter(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.7,
                                      color: AppTheme.mutedText(context),
                                    ),
                                  ),
                                ),
                                Expanded(child: Divider(color: AppTheme.border(context))),
                              ],
                            ),

                            const SizedBox(height: 14),

                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    key: const Key('demo_officer_button'),
                                    onPressed: busy ? null : () => _enterDemo(UserRole.OFFICER),
                                    icon: _loadingDemoRole == UserRole.OFFICER
                                        ? const SizedBox(
                                            width: 14,
                                            height: 14,
                                            child: CircularProgressIndicator(strokeWidth: 2),
                                          )
                                        : const Icon(Icons.shield_outlined, size: 17, color: AppTheme.primaryColor),
                                    label: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        'Demo Officer',
                                        maxLines: 1,
                                        style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                                      side: BorderSide(color: AppTheme.primaryColor.withValues(alpha: 0.45)),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    key: const Key('demo_supervisor_button'),
                                    onPressed: busy ? null : () => _enterDemo(UserRole.SUPERVISOR),
                                    icon: _loadingDemoRole == UserRole.SUPERVISOR
                                        ? const SizedBox(
                                            width: 14,
                                            height: 14,
                                            child: CircularProgressIndicator(strokeWidth: 2),
                                          )
                                        : const Icon(Icons.admin_panel_settings_outlined, size: 17, color: AppTheme.infoColor),
                                    label: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        'Demo Supervisor',
                                        maxLines: 1,
                                        style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
                                      side: BorderSide(color: AppTheme.infoColor.withValues(alpha: 0.45)),
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 10),

                            Text(
                              'Demo login: ${DemoDataService.demoOfficerEmail} or ${DemoDataService.demoSupervisorEmail}\nPassword: ${DemoDataService.demoOfficerPassword}',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.inter(
                                fontSize: 10.5,
                                color: AppTheme.mutedText(context),
                                height: 1.4,
                              ),
                            ),

                            const SizedBox(height: 18),

                            Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 4,
                              runSpacing: 4,
                              children: [
                                Text(
                                  'New field officer?',
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    color: AppTheme.secondaryText(context),
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => const RegistrationScreen(),
                                      ),
                                    );
                                  },
                                  child: Text(
                                    'Register Account',
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.primaryColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.05),
                ],
              ),
            ),
          ),
        ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}
