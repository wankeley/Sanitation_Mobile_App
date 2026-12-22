import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/issue_model.dart';
import '../providers/app_providers.dart';
import '../services/database_helper.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class HelpAndSupportScreen extends StatefulWidget {
  const HelpAndSupportScreen({super.key});

  @override
  State<HelpAndSupportScreen> createState() => _HelpAndSupportScreenState();
}

class _HelpAndSupportScreenState extends State<HelpAndSupportScreen> {
  final TextEditingController _messageController = TextEditingController();
  bool _isSending = false;

  final List<Map<String, String>> _faqs = const [
    {
      'question': 'How do I submit an inspection report?',
      'answer':
          'From the Officer dashboard, tap "New Inspection", enter the premises details, pin the site on the map, add findings and optional photos, then submit.',
    },
    {
      'question': 'How do I complete an assigned inspection?',
      'answer':
          'Open the "Patrol" tab or tap an assigned inspection on Home. You can mark it In Progress or complete it directly with findings and evidence photos.',
    },
    {
      'question': 'How do I report a sanitation offence?',
      'answer':
          'Tap "Report Offence" on the Officer dashboard, enter violator details and incident description, select the location, attach optional photos, and submit for supervisor review.',
    },
    {
      'question': 'How do supervisors approve or refer cases?',
      'answer':
          'Open the "Approvals" tab on the Supervisor dashboard, tap any pending case, and choose Approve, Reject, or Refer to Court.',
    },
    {
      'question': 'How do Demo Accounts work?',
      'answer':
          'Use "Demo Officer" or "Demo Supervisor" on the sign-in screen to explore the app offline with realistic local sample data. You can switch roles anytime from the banner or Profile.',
    },
    {
      'question': 'How do I export a PDF report?',
      'answer':
          'Supervisors can open the "Reports" tab, choose a date range, review the live summary charts, and tap "Generate PDF Report" to print or share.',
    },
  ];

  Future<void> _sendMessage() async {
    final message = _messageController.text.trim();
    if (message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your message before sending.'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    setState(() => _isSending = true);
    try {
      final user = Provider.of<UserProvider>(context, listen: false).currentUser;
      await DatabaseHelper.instance.insertIssue(
        Issue(
          title: 'Support Request from ${user?.fullName ?? 'User'}',
          description: message,
          status: 'OPEN',
          assignedUserId: user?.id,
          updatedAt: DateTime.now(),
        ),
      );
      _messageController.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Support request submitted successfully.'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not send message: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _launchEmail(String email) async {
    final uri = Uri(
      scheme: 'mailto',
      path: email,
      query: 'subject=${Uri.encodeComponent('SaniTrack Support Request')}',
    );
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open mail app on this device.'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Email is unavailable on this device or simulator.'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _launchPhone(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open Phone app on this device.'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Calling is unavailable on this device or simulator.'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  void _showGuideSheet(String title, List<String> points) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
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
              title,
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppTheme.primaryText(ctx),
              ),
            ),
            const SizedBox(height: 14),
            ...points.map(
              (point) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.check_circle_outline_rounded,
                        size: 18, color: AppTheme.primaryColor),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        point,
                        style: GoogleFonts.inter(
                          fontSize: 13.5,
                          color: AppTheme.secondaryText(ctx),
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Help & Support')),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppTheme.heroGradient,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.support_agent_rounded, color: AppTheme.primaryLight, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'How can we help?',
                        style: GoogleFonts.inter(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Guides, FAQs, and direct support for SaniTrack',
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          color: const Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),
          const SectionHeader(title: 'Frequently Asked Questions'),
          const SizedBox(height: 10),

          ..._faqs.map(
            (faq) => AppCard(
              margin: const EdgeInsets.only(bottom: 10),
              padding: EdgeInsets.zero,
              child: Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                  childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                  title: Text(
                    faq['question']!,
                    style: GoogleFonts.inter(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.primaryText(context),
                    ),
                  ),
                  children: [
                    Text(
                      faq['answer']!,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: AppTheme.secondaryText(context),
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 20),
          const SectionHeader(title: 'Contact Support'),
          const SizedBox(height: 10),

          _buildContactTile(
            context,
            icon: Icons.email_outlined,
            title: 'Email Support',
            subtitle: 'support@sanitrack.com',
            onTap: () => _launchEmail('support@sanitrack.com'),
          ),
          _buildContactTile(
            context,
            icon: Icons.phone_outlined,
            title: 'Phone Support',
            subtitle: '+233 30 200 1234',
            onTap: () => _launchPhone('+233302001234'),
          ),

          const SizedBox(height: 14),
          Text(
            'Submit a Support Ticket',
            style: GoogleFonts.inter(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.primaryText(context),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _messageController,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: 'Describe your issue or question...',
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _isSending ? null : _sendMessage,
              icon: _isSending
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.send_rounded, size: 18),
              label: const Text('Submit Request'),
            ),
          ),

          const SizedBox(height: 22),
          const SectionHeader(title: 'Resources'),
          const SizedBox(height: 10),

          _buildContactTile(
            context,
            icon: Icons.menu_book_outlined,
            title: 'Field Officer Guide',
            subtitle: 'Best practices for inspections & evidence',
            onTap: () => _showGuideSheet('Field Officer Guide', const [
              'Always verify the premises name and street address before saving.',
              'Pin the exact incident location on the map for hotspot tracking.',
              'Attach clear photo evidence when reporting non-compliance.',
              'Use the SMS notice templates for timely follow-up with violators.',
            ]),
          ),
          _buildContactTile(
            context,
            icon: Icons.admin_panel_settings_outlined,
            title: 'Supervisor Checklist',
            subtitle: 'Managing approvals, assignments, and PDFs',
            onTap: () => _showGuideSheet('Supervisor Checklist', const [
              'Review pending offence reports daily and notify officers of decisions.',
              'Assign follow-up inspections with accurate map coordinates.',
              'Use the Reports tab to monitor weekly compliance trends and export PDFs.',
              'Keep the Officer Directory patrol zones updated as shifts change.',
            ]),
          ),
          _buildContactTile(
            context,
            icon: Icons.feedback_outlined,
            title: 'Send Feedback',
            subtitle: 'Help improve SaniTrack workflows',
            onTap: () => _launchEmail('feedback@sanitrack.com'),
          ),

          const SizedBox(height: 24),
        ],
        ),
      ),
    );
  }

  Widget _buildContactTile(
    BuildContext context, {
    required IconData icon,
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
              color: AppTheme.primaryColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppTheme.primaryColor, size: 20),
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
          Icon(Icons.chevron_right_rounded, size: 20, color: AppTheme.mutedText(context)),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }
}
