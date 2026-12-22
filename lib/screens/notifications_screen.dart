import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/app_notification_model.dart';
import '../providers/app_providers.dart';
import '../services/database_helper.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<AppNotification> _notifications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() => _isLoading = true);
    final user = Provider.of<UserProvider>(context, listen: false).currentUser;
    if (user == null || user.id == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    final notifications = await DatabaseHelper.instance.getNotificationsForUser(user.id!);
    if (mounted) {
      setState(() {
        _notifications = notifications;
        _isLoading = false;
      });
    }
  }

  Future<void> _markAllAsRead() async {
    final user = Provider.of<UserProvider>(context, listen: false).currentUser;
    if (user == null || user.id == null) return;

    await DatabaseHelper.instance.markAllNotificationsAsRead(user.id!);
    _loadNotifications();
  }

  Future<void> _markAsRead(AppNotification notification) async {
    if (notification.isRead || notification.id == null) return;
    await DatabaseHelper.instance.markNotificationAsRead(notification.id!);
    _loadNotifications();
  }

  String _timeAgo(DateTime dateTime) {
    final diff = DateTime.now().difference(dateTime);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${(diff.inDays / 7).floor()}w ago';
  }

  IconData _getTypeIcon(String type) {
    switch (type) {
      case 'inspection_completed':
        return Icons.assignment_turned_in_outlined;
      case 'inspection_assigned':
        return Icons.assignment_ind_outlined;
      case 'new_offence':
        return Icons.report_problem_outlined;
      case 'case_approved':
        return Icons.check_circle_outline_rounded;
      case 'case_rejected':
        return Icons.cancel_outlined;
      case 'court_referral':
        return Icons.gavel_outlined;
      default:
        return Icons.notifications_none_outlined;
    }
  }

  Color _getTypeColor(String type) {
    switch (type) {
      case 'inspection_completed':
        return AppTheme.infoColor;
      case 'inspection_assigned':
        return AppTheme.primaryColor;
      case 'new_offence':
        return AppTheme.errorColor;
      case 'case_approved':
        return AppTheme.successColor;
      case 'case_rejected':
        return AppTheme.warningColor;
      case 'court_referral':
        return AppTheme.courtColor;
      default:
        return AppTheme.primaryColor;
    }
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount = _notifications.where((n) => !n.isRead).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (unreadCount > 0)
            TextButton.icon(
              onPressed: _markAllAsRead,
              icon: const Icon(Icons.done_all_rounded, size: 17),
              label: const Text('Mark all read'),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadNotifications,
        color: AppTheme.primaryColor,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
            : _notifications.isEmpty
                ? ListView(
                    children: const [
                      SizedBox(height: 80),
                      EmptyStateView(
                        icon: Icons.notifications_off_outlined,
                        title: 'No notifications yet',
                        subtitle: 'Updates about inspections and offence reports will appear here.',
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _notifications.length,
                    itemBuilder: (context, index) {
                      final notification = _notifications[index];
                      final typeColor = _getTypeColor(notification.type);
                      final isUnread = !notification.isRead;

                      return AppCard(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        backgroundColor: isUnread
                            ? AppTheme.cardBg(context)
                            : AppTheme.subtleBg(context),
                        borderColor: isUnread
                            ? typeColor.withValues(alpha: 0.35)
                            : AppTheme.border(context),
                        onTap: () => _markAsRead(notification),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                color: typeColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                _getTypeIcon(notification.type),
                                color: typeColor,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          notification.title,
                                          style: GoogleFonts.inter(
                                            fontSize: 14,
                                            fontWeight: isUnread
                                                ? FontWeight.w700
                                                : FontWeight.w600,
                                            color: AppTheme.primaryText(context),
                                          ),
                                        ),
                                      ),
                                      if (isUnread)
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: typeColor,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    notification.message,
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      color: AppTheme.secondaryText(context),
                                      height: 1.35,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    _timeAgo(notification.createdAt),
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      color: AppTheme.mutedText(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ).animate(delay: (index * 30).ms).fadeIn();
                    },
                  ),
      ),
    );
  }
}
