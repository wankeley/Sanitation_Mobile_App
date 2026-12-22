import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/app_notification_model.dart';
import '../providers/app_providers.dart';
import '../services/database_helper.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'all_cases_screen.dart';
import 'map_view_screen.dart';
import 'notifications_screen.dart';
import 'officer_management_screen.dart';
import 'pending_approvals_screen.dart';
import 'profile_screen.dart';
import 'reports_screen.dart';
import 'supervisor_assignment_screen.dart';

class SupervisorDashboardScreen extends StatefulWidget {
  const SupervisorDashboardScreen({super.key});

  @override
  State<SupervisorDashboardScreen> createState() => _SupervisorDashboardScreenState();
}

class _SupervisorDashboardScreenState extends State<SupervisorDashboardScreen> {
  int _selectedTab = 0;
  String? _requestedApprovalFilter;
  int _pendingCount = 0;
  int _approvedCount = 0;
  int _courtCount = 0;
  int _activeOfficers = 0;
  int _casesThisWeek = 0;
  int _totalInspections = 0;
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
      final userId = user?.id ?? '';

      final pending = await DatabaseHelper.instance.getOffenceCountByStatus('PENDING');
      final approved = await DatabaseHelper.instance.getOffenceCountByStatus('APPROVED');
      final court = await DatabaseHelper.instance.getOffenceCountByStatus('COURT_REFERRAL');
      final officers = await DatabaseHelper.instance.getOfficerCount();
      final casesWeek = await DatabaseHelper.instance.getCasesThisWeek();
      final inspections = await DatabaseHelper.instance.getTotalInspectionCount();
      final notifications =
          await DatabaseHelper.instance.getNotificationsForUser(userId, limit: 5);
      final unreadCount = await DatabaseHelper.instance.getUnreadNotificationCount(userId);

      if (mounted) {
        setState(() {
          _pendingCount = pending;
          _approvedCount = approved;
          _courtCount = court;
          _activeOfficers = officers;
          _casesThisWeek = casesWeek;
          _totalInspections = inspections;
          _recentNotifications = notifications;
          _unreadNotificationCount = unreadCount;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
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

  void _openApprovalsTab(String filter) {
    setState(() {
      _requestedApprovalFilter = filter;
      _selectedTab = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildOverviewTab(context),
      PendingApprovalsScreen(
        embedded: true,
        requestedFilter: _requestedApprovalFilter,
      ),
      const MapViewScreen(embedded: true),
      const ReportsScreen(embedded: true),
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
              if (index != 1) _requestedApprovalFilter = null;
            });
          },
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard_rounded),
              label: 'Overview',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: _pendingCount > 0,
                label: Text('$_pendingCount'),
                child: const Icon(Icons.fact_check_outlined),
              ),
              selectedIcon: Badge(
                isLabelVisible: _pendingCount > 0,
                label: Text('$_pendingCount'),
                child: const Icon(Icons.fact_check_rounded),
              ),
              label: 'Approvals',
            ),
            const NavigationDestination(
              icon: Icon(Icons.map_outlined),
              selectedIcon: Icon(Icons.map_rounded),
              label: 'Map',
            ),
            const NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart_rounded),
              label: 'Reports',
            ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewTab(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);
    final settings = Provider.of<SettingsProvider>(context);
    final user = userProvider.currentUser;
    final firstName = (user?.fullName ?? 'Supervisor').split(' ').first;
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
              child: const Icon(
                Icons.admin_panel_settings_outlined,
                color: AppTheme.primaryColor,
                size: 19,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Command Center',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primaryText(context),
                    ),
                  ),
                  Text(
                    'Sanitation Compliance & Approvals',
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
                      backgroundColor: AppTheme.infoColor,
                      child: Text(
                        firstName.isNotEmpty ? firstName[0].toUpperCase() : 'S',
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
                            'Welcome, $firstName',
                            style: GoogleFonts.inter(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            isDemo
                                ? 'Supervisor · Interactive Demo Mode'
                                : 'Supervisor Operations · Realtime Enforcement',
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
              const SectionHeader(title: 'Enforcement Overview'),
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
                      title: 'Pending Review',
                      value: '$_pendingCount',
                      icon: Icons.pending_actions_rounded,
                      color: AppTheme.warningColor,
                      onTap: () => _openApprovalsTab('PENDING'),
                    ),
                    MetricCard(
                      title: 'Approved Cases',
                      value: '$_approvedCount',
                      icon: Icons.check_circle_outline_rounded,
                      color: AppTheme.successColor,
                      onTap: () => _openApprovalsTab('APPROVED'),
                    ),
                    MetricCard(
                      title: 'Court Referrals',
                      value: '$_courtCount',
                      icon: Icons.gavel_rounded,
                      color: AppTheme.courtColor,
                      onTap: () => _openApprovalsTab('COURT_REFERRAL'),
                    ),
                    MetricCard(
                      title: 'Active Officers',
                      value: '$_activeOfficers',
                      icon: Icons.groups_rounded,
                      color: AppTheme.infoColor,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const OfficerManagementScreen()),
                        );
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Weekly Operations Summary
                AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildSummaryStat(
                          context,
                          label: 'Cases This Week',
                          value: '$_casesThisWeek',
                          icon: Icons.trending_up_rounded,
                          color: AppTheme.errorColor,
                        ),
                      ),
                      Container(
                        height: 36,
                        width: 1,
                        color: AppTheme.border(context),
                      ),
                      Expanded(
                        child: _buildSummaryStat(
                          context,
                          label: 'Total Inspections',
                          value: '$_totalInspections',
                          icon: Icons.assignment_turned_in_outlined,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 22),
              const SectionHeader(title: 'Operations Controls'),
              const SizedBox(height: 12),

              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.5,
                children: [
                  _buildControlCard(
                    context,
                    title: 'Officer Directory',
                    subtitle: 'Manage field team',
                    icon: Icons.people_alt_outlined,
                    color: AppTheme.infoColor,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const OfficerManagementScreen()),
                      );
                    },
                  ),
                  _buildControlCard(
                    context,
                    title: 'Assign Inspection',
                    subtitle: 'Dispatch site audit',
                    icon: Icons.assignment_ind_outlined,
                    color: AppTheme.warningColor,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const SupervisorAssignmentScreen()),
                      );
                    },
                  ),
                  _buildControlCard(
                    context,
                    title: 'All Offences',
                    subtitle: 'Search case archive',
                    icon: Icons.folder_outlined,
                    color: AppTheme.primaryColor,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const AllCasesScreen()),
                      );
                    },
                  ),
                  _buildControlCard(
                    context,
                    title: 'Analytics & PDF',
                    subtitle: 'Export reports',
                    icon: Icons.picture_as_pdf_outlined,
                    color: AppTheme.courtColor,
                    onTap: () => setState(() => _selectedTab = 3),
                  ),
                ],
              ),

              if (settings.notificationsEnabled && _recentNotifications.isNotEmpty) ...[
                const SizedBox(height: 22),
                SectionHeader(
                  title: 'Activity Feed',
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

  Widget _buildSummaryStat(
    BuildContext context, {
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppTheme.primaryText(context),
              ),
            ),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11,
                color: AppTheme.secondaryText(context),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildControlCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primaryText(context),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                subtitle,
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  color: AppTheme.secondaryText(context),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
