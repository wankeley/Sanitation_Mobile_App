import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../models/app_notification_model.dart';
import '../models/offence_model.dart';
import '../services/database_helper.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'send_sms_screen.dart';

class PendingApprovalsScreen extends StatefulWidget {
  final bool embedded;
  final String? requestedFilter;

  const PendingApprovalsScreen({
    super.key,
    this.embedded = false,
    this.requestedFilter,
  });

  @override
  State<PendingApprovalsScreen> createState() => _PendingApprovalsScreenState();
}

class _PendingApprovalsScreenState extends State<PendingApprovalsScreen> {
  List<Offence> _cases = [];
  Map<String, String> _userNamesById = {};
  bool _isLoading = true;
  String _filterStatus = 'PENDING';

  @override
  void initState() {
    super.initState();
    if (widget.requestedFilter != null) {
      _filterStatus = widget.requestedFilter!;
    }
    DatabaseHelper.instance.dataRevision.addListener(_onDataChanged);
    _loadCases();
  }

  @override
  void didUpdateWidget(covariant PendingApprovalsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.requestedFilter != null &&
        widget.requestedFilter != oldWidget.requestedFilter) {
      setState(() => _filterStatus = widget.requestedFilter!);
    }
  }

  @override
  void dispose() {
    DatabaseHelper.instance.dataRevision.removeListener(_onDataChanged);
    super.dispose();
  }

  void _onDataChanged() {
    _loadCases(silent: true);
  }

  Future<void> _loadCases({bool silent = false}) async {
    if (!silent) setState(() => _isLoading = true);
    try {
      final cases = await DatabaseHelper.instance.getAllOffences();
      final users = await DatabaseHelper.instance.getAllUsers();
      final nameMap = <String, String>{};
      for (final u in users) {
        if (u.id != null) nameMap[u.id!] = u.fullName;
      }

      if (mounted) {
        setState(() {
          _cases = cases;
          _userNamesById = nameMap;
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
    final reporterName =
        offence.reportedBy != null ? _userNamesById[offence.reportedBy!] : null;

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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          offence.violatorName,
                          style: GoogleFonts.inter(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryText(ctx),
                          ),
                        ),
                        if (offence.violatorId != null && offence.violatorId!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              'ID / License: ${offence.violatorId}',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: AppTheme.secondaryText(ctx),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  StatusBadge(status: offence.status),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 14,
                runSpacing: 6,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.calendar_today_outlined,
                          size: 13, color: AppTheme.mutedText(ctx)),
                      const SizedBox(width: 5),
                      Text(
                        DateFormat('MMM dd, yyyy • HH:mm').format(offence.incidentDateTime),
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppTheme.secondaryText(ctx),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.my_location_rounded,
                          size: 13, color: AppTheme.mutedText(ctx)),
                      const SizedBox(width: 5),
                      Text(
                        '${offence.latitude.toStringAsFixed(4)}, ${offence.longitude.toStringAsFixed(4)}',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppTheme.secondaryText(ctx),
                        ),
                      ),
                    ],
                  ),
                  if (reporterName != null && reporterName.isNotEmpty)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.shield_outlined,
                            size: 13, color: AppTheme.mutedText(ctx)),
                        const SizedBox(width: 5),
                        Text(
                          'Reported by $reporterName',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: AppTheme.secondaryText(ctx),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              if (offence.contactInfo != null && offence.contactInfo!.isNotEmpty) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(Icons.phone_outlined, size: 14, color: AppTheme.mutedText(ctx)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        offence.contactInfo!,
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primaryText(ctx),
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SendSMSScreen(
                              recipientName: offence.violatorName,
                              recipientPhone: offence.contactInfo!,
                              caseDescription: offence.description,
                            ),
                          ),
                        );
                      },
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: const Icon(Icons.sms_outlined, size: 15),
                      label: const Text('SMS Notice', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.subtleBg(ctx),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'INCIDENT DESCRIPTION',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: AppTheme.mutedText(ctx),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      offence.description,
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        color: AppTheme.primaryText(ctx),
                        height: 1.45,
                      ),
                    ),
                  ],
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
                            final reporter = offence.reportedBy != null
                                ? _userNamesById[offence.reportedBy!]
                                : null;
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
                                        DateFormat('MMM dd, yyyy')
                                            .format(offence.incidentDateTime),
                                        style: GoogleFonts.inter(
                                          fontSize: 11.5,
                                          color: AppTheme.mutedText(context),
                                        ),
                                      ),
                                      if (reporter != null && reporter.isNotEmpty) ...[
                                        const SizedBox(width: 10),
                                        Icon(Icons.shield_outlined,
                                            size: 12.5, color: AppTheme.mutedText(context)),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            reporter,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.inter(
                                              fontSize: 11.5,
                                              color: AppTheme.mutedText(context),
                                            ),
                                          ),
                                        ),
                                      ] else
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
