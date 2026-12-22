import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../models/app_notification_model.dart';
import '../models/offence_model.dart';
import '../services/database_helper.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class PendingApprovalsScreen extends StatefulWidget {
  final bool embedded;

  const PendingApprovalsScreen({super.key, this.embedded = false});

  @override
  State<PendingApprovalsScreen> createState() => _PendingApprovalsScreenState();
}

class _PendingApprovalsScreenState extends State<PendingApprovalsScreen> {
  List<Offence> _cases = [];
  bool _isLoading = true;
  String _filterStatus = 'PENDING';

  @override
  void initState() {
    super.initState();
    _loadCases();
  }

  Future<void> _loadCases() async {
    setState(() => _isLoading = true);
    try {
      final cases = await DatabaseHelper.instance.getAllOffences();
      if (mounted) {
        setState(() {
          _cases = cases;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<Offence> get _filteredCases {
    if (_filterStatus == 'ALL') return _cases;
    return _cases.where((c) => c.status == _filterStatus).toList();
  }

  int _countByStatus(String status) => _cases.where((c) => c.status == status).length;

  String _notificationTypeForStatus(String status) {
    switch (status) {
      case 'APPROVED':
        return 'case_approved';
      case 'REJECTED':
        return 'case_rejected';
      case 'COURT_REFERRAL':
        return 'court_referral';
      default:
        return 'status_changed';
    }
  }

  Future<void> _updateStatus(Offence offence, String newStatus) async {
    try {
      if (offence.id == null) {
        throw Exception('Invalid case ID.');
      }

      await DatabaseHelper.instance.updateOffenceStatus(offence.id!, newStatus);

      if (offence.reportedBy != null && offence.reportedBy!.isNotEmpty) {
        await DatabaseHelper.instance.insertNotification(
          AppNotification(
            forUserId: offence.reportedBy!,
            title: 'Case ${AppTheme.statusLabel(newStatus)}',
            message:
                'Your report against ${offence.violatorName} is now ${AppTheme.statusLabel(newStatus).toLowerCase()}.',
            type: _notificationTypeForStatus(newStatus),
            relatedId: offence.id,
          ),
        );
      }

      await _loadCases();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Case marked ${AppTheme.statusLabel(newStatus).toLowerCase()}.',
            ),
            backgroundColor: AppTheme.statusColor(newStatus),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating case: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  void _showReviewSheet(Offence offence) {
    final hasPhoto = offence.photoPath != null &&
        offence.photoPath!.isNotEmpty &&
        File(offence.photoPath!).existsSync();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        child: SingleChildScrollView(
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
              if (hasPhoto) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.file(
                    File(offence.photoPath!),
                    height: 160,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: 14),
              ],
              Row(
                children: [
                  Expanded(
                    child: Text(
                      offence.violatorName,
                      style: GoogleFonts.inter(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primaryText(ctx),
                      ),
                    ),
                  ),
                  StatusBadge(status: offence.status),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.subtleBg(ctx),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  offence.description,
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    color: AppTheme.primaryText(ctx),
                    height: 1.45,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              if (offence.status == 'PENDING') ...[
                _buildActionButton(
                  icon: Icons.check_circle_outline_rounded,
                  label: 'Approve Case',
                  color: AppTheme.successColor,
                  onTap: () {
                    Navigator.pop(ctx);
                    _updateStatus(offence, 'APPROVED');
                  },
                ),
                const SizedBox(height: 10),
                _buildActionButton(
                  icon: Icons.gavel_rounded,
                  label: 'Refer to Court',
                  color: AppTheme.courtColor,
                  onTap: () {
                    Navigator.pop(ctx);
                    _updateStatus(offence, 'COURT_REFERRAL');
                  },
                ),
                const SizedBox(height: 10),
                _buildActionButton(
                  icon: Icons.cancel_outlined,
                  label: 'Reject Case',
                  color: AppTheme.errorColor,
                  onTap: () {
                    Navigator.pop(ctx);
                    _updateStatus(offence, 'REJECTED');
                  },
                ),
              ] else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.statusColor(offence.status).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Decision finalized: ${AppTheme.statusLabel(offence.status)}.',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.statusColor(offence.status),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, color: color, size: 20),
        label: Text(
          label,
          style: GoogleFonts.inter(color: color, fontWeight: FontWeight.w700),
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor: color.withValues(alpha: 0.08),
          side: BorderSide(color: color.withValues(alpha: 0.3)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredCases;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.embedded,
        title: const Text('Case Approvals'),
      ),
      body: RefreshIndicator(
        onRefresh: _loadCases,
        color: AppTheme.primaryColor,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.cardBg(context),
                border: Border(bottom: BorderSide(color: AppTheme.border(context))),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    _buildFilterChip('Pending', 'PENDING', _countByStatus('PENDING')),
                    const SizedBox(width: 8),
                    _buildFilterChip('All', 'ALL', _cases.length),
                    const SizedBox(width: 8),
                    _buildFilterChip('Approved', 'APPROVED', _countByStatus('APPROVED')),
                    const SizedBox(width: 8),
                    _buildFilterChip('Court', 'COURT_REFERRAL', _countByStatus('COURT_REFERRAL')),
                    const SizedBox(width: 8),
                    _buildFilterChip('Rejected', 'REJECTED', _countByStatus('REJECTED')),
                  ],
                ),
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
                  : filtered.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 60),
                            EmptyStateView(
                              icon: Icons.fact_check_outlined,
                              title: 'No cases in this queue',
                              subtitle: 'Switch filters above to inspect other case statuses.',
                            ),
                          ],
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final offence = filtered[index];
                            return AppCard(
                              margin: const EdgeInsets.only(bottom: 12),
                              onTap: () => _showReviewSheet(offence),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          offence.violatorName,
                                          style: GoogleFonts.inter(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.primaryText(context),
                                          ),
                                        ),
                                      ),
                                      StatusBadge(status: offence.status, compact: true),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    offence.description,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(
                                      fontSize: 12.5,
                                      color: AppTheme.secondaryText(context),
                                      height: 1.4,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Icon(Icons.calendar_today_outlined,
                                          size: 12.5, color: AppTheme.mutedText(context)),
                                      const SizedBox(width: 5),
                                      Text(
                                        DateFormat('MMM dd, yyyy • HH:mm')
                                            .format(offence.incidentDateTime),
                                        style: GoogleFonts.inter(
                                          fontSize: 11.5,
                                          color: AppTheme.mutedText(context),
                                        ),
                                      ),
                                      const Spacer(),
                                      if (offence.status == 'PENDING')
                                        Text(
                                          'Review',
                                          style: GoogleFonts.inter(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.primaryColor,
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String status, int count) {
    final isSelected = _filterStatus == status;
    final chipColor = status == 'ALL' ? AppTheme.primaryColor : AppTheme.statusColor(status);

    return ChoiceChip(
      selected: isSelected,
      showCheckmark: false,
      label: Text(
        '$label ($count)',
        style: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isSelected ? Colors.white : AppTheme.secondaryText(context),
        ),
      ),
      selectedColor: chipColor,
      backgroundColor: AppTheme.subtleBg(context),
      side: BorderSide(color: isSelected ? chipColor : AppTheme.border(context)),
      onSelected: (_) => setState(() => _filterStatus = status),
    );
  }
}
