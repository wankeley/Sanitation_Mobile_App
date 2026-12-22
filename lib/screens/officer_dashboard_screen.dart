import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:provider/provider.dart';
import '../models/app_notification_model.dart';
import '../models/inspection_model.dart';
import '../providers/app_providers.dart';
import '../services/database_helper.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'inspection_form_screen.dart';
import 'my_cases_screen.dart';
import 'notifications_screen.dart';
import 'offence_report_screen.dart';
import 'patrol_area_screen.dart';
import 'profile_screen.dart';

class OfficerDashboardScreen extends StatefulWidget {
  const OfficerDashboardScreen({super.key});

  @override
  State<OfficerDashboardScreen> createState() => _OfficerDashboardScreenState();
}

class _OfficerDashboardScreenState extends State<OfficerDashboardScreen> {
  int _selectedTab = 0;
  bool? _patrolPreferList;
  int _inspectionsCompleted = 0;
  int _inspectionsPending = 0;
  int _offencesReported = 0;
  int _totalInspections = 0;
  List<SanitationInspection> _upcomingInspections = [];
  List<AppNotification> _recentNotifications = [];
  int _unreadNotificationCount = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    DatabaseHelper.instance.dataRevision.addListener(_onDataChanged);
    _loadStats();
  }

  @override
  void dispose() {
    DatabaseHelper.instance.dataRevision.removeListener(_onDataChanged);
    super.dispose();
  }

  void _onDataChanged() {
    _loadStats(silent: true);
  }

  Future<void> _loadStats({bool silent = false}) async {
    if (!mounted) return;
    if (!silent) setState(() => _isLoading = true);
    try {
      final user = Provider.of<UserProvider>(context, listen: false).currentUser;
      final officerId = user?.id ?? '';
      if (officerId.isEmpty) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      final completed = await DatabaseHelper.instance.getCompletedInspectionCount(officerId);
      final pending = await DatabaseHelper.instance.getPendingInspectionCount(officerId);
      final offences = await DatabaseHelper.instance.getOffenceCountByOfficer(officerId);
      final inspections = await DatabaseHelper.instance.getInspectionsByOfficer(officerId);
      final notifications =
          await DatabaseHelper.instance.getNotificationsForUser(officerId, limit: 5);
      final unreadCount = await DatabaseHelper.instance.getUnreadNotificationCount(officerId);

      if (mounted) {
        setState(() {
          _inspectionsCompleted = completed;
          _inspectionsPending = pending;
          _offencesReported = offences;
          _totalInspections = inspections.length;
          _upcomingInspections = inspections
              .where((i) => i.status != 'COMPLETED')
              .take(3)
              .toList();
          _recentNotifications = notifications;
          _unreadNotificationCount = unreadCount;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  double get _completionRate {
    if (_totalInspections == 0) return 0.0;
    return (_inspectionsCompleted / _totalInspections).clamp(0.0, 1.0);
  }

  String _timeAgo(DateTime dateTime) {
    final diff = DateTime.now().difference(dateTime);
    if (diff.inSeconds < 60) return 'Now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  void _openNotifications() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NotificationsScreen()),
    );
  }

  void _goToPatrol({bool? listMode}) {
    setState(() {
      _patrolPreferList = listMode;
      _selectedTab = 2;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildHomeTab(context),
      const MyCasesScreen(embedded: true),
      PatrolAreaScreen(embedded: true, preferListView: _patrolPreferList),
      const ProfileScreen(embedded: true),
    ];

    return Scaffold(
      body: IndexedStack(index: _selectedTab, children: pages),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: AppTheme.border(context), width: 1)),
        ),
        child: NavigationBar(
          selectedIndex: _selectedTab,
          onDestinationSelected: (index) {
            setState(() {
              _selectedTab = index;
              if (index != 2) _patrolPreferList = null;
            });
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard_rounded),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.folder_outlined),
              selectedIcon: Icon(Icons.folder_rounded),
              label: 'My Cases',
            ),
            NavigationDestination(
              icon: Icon(Icons.map_outlined),
              selectedIcon: Icon(Icons.map_rounded),
              label: 'Patrol',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeTab(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);
    final settings = Provider.of<SettingsProvider>(context);
    final user = userProvider.currentUser;
    final firstName = (user?.fullName ?? 'Officer').split(' ').first;
    final isDemo = userProvider.isDemoMode;
    final showBadge = settings.notificationsEnabled && _unreadNotificationCount > 0;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.shield_outlined, color: AppTheme.primaryColor, size: 19),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SaniTrack Field Ops',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primaryText(context),
                    ),
                  ),
                  Text(
                    user?.patrolArea ?? 'Central Patrol Zone',
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      color: AppTheme.secondaryText(context),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: settings.notificationsEnabled
                ? 'Notifications'
                : 'Notifications (muted)',
            onPressed: _openNotifications,
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  settings.notificationsEnabled
                      ? Icons.notifications_none_rounded
                      : Icons.notifications_off_outlined,
                ),
                if (showBadge)
                  Positioned(
                    right: -3,
                    top: -3,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: AppTheme.errorColor,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(minWidth: 15, minHeight: 15),
                      child: Text(
                        _unreadNotificationCount > 9 ? '9+' : '$_unreadNotificationCount',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadStats,
        color: AppTheme.primaryColor,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const DemoModeBanner(),

              // Greeting Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: AppTheme.heroGradient,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: AppTheme.primaryColor,
                      child: Text(
                        firstName.isNotEmpty ? firstName[0].toUpperCase() : 'O',
                        style: GoogleFonts.inter(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Welcome back, $firstName',
                            style: GoogleFonts.inter(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            isDemo
                                ? 'Field Officer · Interactive Demo Mode'
                                : 'Active Field Officer · Cloud Sync Enabled',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: const Color(0xFF94A3B8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              const SectionHeader(title: 'Inspection Metrics'),
              const SizedBox(height: 12),

              if (_isLoading)
                const SizedBox(
                  height: 150,
                  child: Center(
                    child: CircularProgressIndicator(color: AppTheme.primaryColor),
                  ),
                )
              else ...[
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.45,
                  children: [
                    MetricCard(
                      title: 'Completed',
                      value: '$_inspectionsCompleted',
                      icon: Icons.check_circle_outline_rounded,
                      color: AppTheme.successColor,
                      onTap: () => _goToPatrol(listMode: true),
                    ),
                    MetricCard(
                      title: 'Active / Planned',
                      value: '$_inspectionsPending',
                      icon: Icons.schedule_rounded,
                      color: AppTheme.warningColor,
                      onTap: () => _goToPatrol(listMode: false),
                    ),
                    MetricCard(
                      title: 'Offences Filed',
                      value: '$_offencesReported',
                      icon: Icons.warning_amber_rounded,
                      color: AppTheme.errorColor,
                      onTap: () => setState(() => _selectedTab = 1),
                    ),
                    MetricCard(
                      title: 'Total Assigned',
                      value: '$_totalInspections',
                      icon: Icons.assignment_outlined,
                      color: AppTheme.infoColor,
                      onTap: () => _goToPatrol(listMode: true),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Completion rate card
                AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Completion Rate',
                            style: GoogleFonts.inter(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.primaryText(context),
                            ),
                          ),
                          Text(
                            '${(_completionRate * 100).round()}%',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.primaryColor,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      LinearPercentIndicator(
                        padding: EdgeInsets.zero,
                        lineHeight: 8,
                        percent: _completionRate,
                        backgroundColor: AppTheme.subtleBg(context),
                        progressColor: AppTheme.primaryColor,
                        barRadius: const Radius.circular(4),
                        animation: true,
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 22),
              const SectionHeader(title: 'Quick Actions'),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: _buildActionButton(
                      context,
                      title: 'Report Offence',
                      subtitle: 'Log violation',
                      icon: Icons.report_problem_outlined,
                      color: AppTheme.errorColor,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const OffenceReportScreen()),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildActionButton(
                      context,
                      title: 'New Inspection',
                      subtitle: 'Site check',
                      icon: Icons.add_task_rounded,
                      color: AppTheme.primaryColor,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const InspectionFormScreen()),
                        );
                      },
                    ),
                  ),
                ],
              ),

              if (_upcomingInspections.isNotEmpty) ...[
                const SizedBox(height: 24),
                SectionHeader(
                  title: 'Assigned Inspections',
                  actionLabel: 'View Patrol',
                  onAction: () => _goToPatrol(),
                ),
                const SizedBox(height: 10),
                ..._upcomingInspections.map((inspection) {
                  return AppCard(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => InspectionFormScreen(existingInspection: inspection),
                        ),
                      );
                    },
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: AppTheme.statusColor(inspection.status).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            AppTheme.statusIcon(inspection.status),
                            color: AppTheme.statusColor(inspection.status),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                inspection.premisesName,
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.primaryText(context),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                inspection.address,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  color: AppTheme.secondaryText(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusBadge(status: inspection.status, compact: true),
                      ],
                    ),
                  );
                }),
              ],

              if (settings.notificationsEnabled && _recentNotifications.isNotEmpty) ...[
                const SizedBox(height: 22),
                SectionHeader(
                  title: 'Recent Activity',
                  actionLabel: 'View All',
                  onAction: _openNotifications,
                ),
                const SizedBox(height: 10),
                ..._recentNotifications.take(3).map((n) {
                  return AppCard(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    onTap: _openNotifications,
                    child: Row(
                      children: [
                        Icon(
                          n.isRead
                              ? Icons.notifications_none_rounded
                              : Icons.notifications_active_outlined,
                          size: 20,
                          color: n.isRead ? AppTheme.mutedText(context) : AppTheme.primaryColor,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                n.title,
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  fontWeight: n.isRead ? FontWeight.w500 : FontWeight.w700,
                                  color: AppTheme.primaryText(context),
                                ),
                              ),
                              Text(
                                n.message,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  color: AppTheme.secondaryText(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _timeAgo(n.createdAt),
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: AppTheme.mutedText(context),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],

              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primaryText(context),
                  ),
                ),
                Text(
                  subtitle,
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    color: AppTheme.secondaryText(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
