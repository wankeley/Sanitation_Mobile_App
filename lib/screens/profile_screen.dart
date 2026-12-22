import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/user_model.dart';
import '../providers/app_providers.dart';
import '../services/database_helper.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'help_and_support_screen.dart';
import 'notifications_screen.dart';
import 'officer_management_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatelessWidget {
  final bool embedded;

  const ProfileScreen({super.key, this.embedded = false});

  void _showEditProfileSheet(BuildContext context, User user) {
    final nameController = TextEditingController(text: user.fullName);
    final phoneController = TextEditingController(text: user.phoneNumber ?? '');
    final areaController = TextEditingController(text: user.patrolArea ?? '');
    final formKey = GlobalKey<FormState>();
    bool saving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.border(ctx),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Edit Profile',
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primaryText(ctx),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Full name is required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone Number',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: areaController,
                  decoration: const InputDecoration(
                    labelText: 'Patrol Area',
                    prefixIcon: Icon(Icons.map_outlined),
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;
                          setSheetState(() => saving = true);
                          try {
                            final updated = user.copyWith(
                              fullName: nameController.text.trim(),
                              phoneNumber: phoneController.text.trim(),
                              patrolArea: areaController.text.trim(),
                            );
                            await DatabaseHelper.instance.updateUser(updated);
                            if (context.mounted) {
                              Provider.of<UserProvider>(context, listen: false)
                                  .updateCurrentUser(updated);
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Profile updated successfully.'),
                                  backgroundColor: AppTheme.successColor,
                                ),
                              );
                            }
                          } catch (e) {
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(
                                  content: Text('Failed to update profile: $e'),
                                  backgroundColor: AppTheme.errorColor,
                                ),
                              );
                            }
                          } finally {
                            if (ctx.mounted) setSheetState(() => saving = false);
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Save Changes'),
                ),
              ],
            ),
          ),
        ),
      ),
    ).whenComplete(() {
      nameController.dispose();
      phoneController.dispose();
      areaController.dispose();
    });
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out of SaniTrack?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final userProvider = Provider.of<UserProvider>(context, listen: false);
              await userProvider.logout();
              if (context.mounted && !embedded) {
                Navigator.of(context).popUntil((route) => route.isFirst);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);
    final user = userProvider.currentUser;
    final roleLabel = user?.role.displayName ?? 'User';
    final isSupervisor =
        user?.role == UserRole.SUPERVISOR || user?.role == UserRole.ADMIN;
    final initials = (user?.fullName ?? 'U')
        .split(' ')
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !embedded,
        title: const Text('Profile'),
        actions: [
          if (user != null)
            IconButton(
              tooltip: 'Edit Profile',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _showEditProfileSheet(context, user),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const DemoModeBanner(),

          // Profile header card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppTheme.heroGradient,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor:
                      isSupervisor ? AppTheme.infoColor : AppTheme.primaryColor,
                  child: Text(
                    initials.isNotEmpty ? initials : 'U',
                    style: GoogleFonts.inter(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.fullName ?? 'User',
                        style: GoogleFonts.inter(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user?.email ?? '',
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          color: const Color(0xFFCBD5E1),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          roleLabel.toUpperCase(),
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Account details
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Account Information',
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primaryText(context),
                  ),
                ),
                const SizedBox(height: 14),
                _buildInfoRow(
                  context,
                  Icons.email_outlined,
                  'Email',
                  user?.email ?? 'Not set',
                ),
                const SizedBox(height: 12),
                _buildInfoRow(
                  context,
                  Icons.phone_outlined,
                  'Phone',
                  (user?.phoneNumber?.isNotEmpty ?? false)
                      ? user!.phoneNumber!
                      : 'Not set',
                ),
                const SizedBox(height: 12),
                _buildInfoRow(
                  context,
                  Icons.map_outlined,
                  'Patrol Area',
                  (user?.patrolArea?.isNotEmpty ?? false)
                      ? user!.patrolArea!
                      : 'Unassigned',
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          const SectionHeader(title: 'Preferences & Tools'),
          const SizedBox(height: 10),

          if (userProvider.isDemoMode) ...[
            _buildMenuTile(
              context,
              icon: Icons.swap_horiz_rounded,
              iconColor: AppTheme.warningColor,
              title: isSupervisor ? 'Switch to Demo Officer' : 'Switch to Demo Supervisor',
              subtitle: 'Preview the other role with local sample data',
              onTap: () => userProvider.switchDemoRole(),
            ),
            _buildMenuTile(
              context,
              icon: Icons.restart_alt_rounded,
              iconColor: AppTheme.warningColor,
              title: 'Reset Demo Data',
              subtitle: 'Restore sample inspections, cases, and notifications',
              onTap: () async {
                DatabaseHelper.instance.resetDemoData();
                if (user != null) {
                  final refreshed = await DatabaseHelper.instance.loginAsDemo(user.role);
                  userProvider.updateCurrentUser(refreshed);
                }
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Demo sample data restored.'),
                      backgroundColor: AppTheme.successColor,
                    ),
                  );
                }
              },
            ),
          ],

          if (isSupervisor)
            _buildMenuTile(
              context,
              icon: Icons.people_alt_outlined,
              iconColor: AppTheme.infoColor,
              title: 'Officer Directory',
              subtitle: 'View, add, or update field officers',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const OfficerManagementScreen()),
              ),
            ),

          _buildMenuTile(
            context,
            icon: Icons.notifications_outlined,
            iconColor: AppTheme.primaryColor,
            title: 'Notifications',
            subtitle: 'View recent alerts and case updates',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
            ),
          ),

          _buildMenuTile(
            context,
            icon: Icons.settings_outlined,
            iconColor: AppTheme.primaryColor,
            title: 'Settings',
            subtitle: 'Appearance, password, and privacy',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),

          _buildMenuTile(
            context,
            icon: Icons.help_outline_rounded,
            iconColor: AppTheme.primaryColor,
            title: 'Help & Support',
            subtitle: 'FAQs, user guide, and contact support',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const HelpAndSupportScreen()),
            ),
          ),

          const SizedBox(height: 20),

          SizedBox(
            width: double.infinity,
            height: 50,
            child: OutlinedButton.icon(
              onPressed: () => _confirmLogout(context),
              icon: const Icon(Icons.logout_rounded, color: AppTheme.errorColor, size: 20),
              label: Text(
                'Sign Out',
                style: GoogleFonts.inter(
                  color: AppTheme.errorColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: AppTheme.errorColor.withValues(alpha: 0.4)),
              ),
            ),
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildInfoRow(BuildContext context, IconData icon, String label, String value) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, color: AppTheme.primaryColor, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  color: AppTheme.mutedText(context),
                ),
              ),
              Text(
                value,
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primaryText(context),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMenuTile(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primaryText(context),
                  ),
                ),
                Text(
                  subtitle,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppTheme.secondaryText(context),
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: AppTheme.mutedText(context),
          ),
        ],
      ),
    );
  }
}
