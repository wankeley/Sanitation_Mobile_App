import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/offence_model.dart';
import '../providers/app_providers.dart';
import '../services/database_helper.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'offence_report_screen.dart';
import 'send_sms_screen.dart';

class MyCasesScreen extends StatefulWidget {
  final bool embedded;

  const MyCasesScreen({super.key, this.embedded = false});

  @override
  State<MyCasesScreen> createState() => _MyCasesScreenState();
}

class _MyCasesScreenState extends State<MyCasesScreen> {
  List<Offence> _cases = [];
  String _filterStatus = 'ALL';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    DatabaseHelper.instance.dataRevision.addListener(_onDataChanged);
    _loadCases();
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
      final user = Provider.of<UserProvider>(context, listen: false).currentUser;
      final List<Offence> cases = (user != null && user.id != null)
          ? await DatabaseHelper.instance.getOffencesByOfficer(user.id!)
          : [];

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

  void _showCaseDetails(Offence offence) {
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
                    height: 180,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: 16),
              ],
              Row(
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
                          Text(
                            'ID: ${offence.violatorId}',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: AppTheme.secondaryText(ctx),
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
                      Icon(Icons.calendar_today_outlined, size: 13, color: AppTheme.mutedText(ctx)),
                      const SizedBox(width: 5),
                      Text(
                        DateFormat('MMM dd, yyyy • HH:mm').format(offence.incidentDateTime),
                        style: GoogleFonts.inter(fontSize: 12, color: AppTheme.secondaryText(ctx)),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.my_location_rounded, size: 13, color: AppTheme.mutedText(ctx)),
                      const SizedBox(width: 5),
                      Text(
                        '${offence.latitude.toStringAsFixed(4)}, ${offence.longitude.toStringAsFixed(4)}',
                        style: GoogleFonts.inter(fontSize: 12, color: AppTheme.secondaryText(ctx)),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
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
                      'DESCRIPTION',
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
              if (offence.contactInfo != null && offence.contactInfo!.isNotEmpty) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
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
                    icon: const Icon(Icons.sms_outlined, size: 18),
                    label: Text('Send SMS to ${offence.contactInfo}'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.embedded,
        title: const Text('My Cases'),
        actions: [
          IconButton(
            tooltip: 'Report Offence',
            icon: const Icon(Icons.add_rounded),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const OffenceReportScreen()),
              ).then((_) => _loadCases());
            },
          ),
        ],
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
                    _buildFilterChip('All', 'ALL', _cases.length),
                    const SizedBox(width: 8),
                    _buildFilterChip('Pending', 'PENDING', _countByStatus('PENDING')),
                    const SizedBox(width: 8),
                    _buildFilterChip('Approved', 'APPROVED', _countByStatus('APPROVED')),
                    const SizedBox(width: 8),
                    _buildFilterChip('Rejected', 'REJECTED', _countByStatus('REJECTED')),
                    const SizedBox(width: 8),
                    _buildFilterChip('Court', 'COURT_REFERRAL', _countByStatus('COURT_REFERRAL')),
                  ],
                ),
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
                  : _filteredCases.isEmpty
                      ? ListView(
                          children: [
                            const SizedBox(height: 60),
                            EmptyStateView(
                              icon: Icons.folder_open_outlined,
                              title: _cases.isEmpty ? 'No reported cases yet' : 'No matching cases',
                              subtitle: _cases.isEmpty
                                  ? 'Sanitation offences you report will appear here for tracking.'
                                  : 'Try selecting a different status filter.',
                              actionLabel: _cases.isEmpty ? 'Report Offence' : null,
                              onAction: _cases.isEmpty
                                  ? () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => const OffenceReportScreen(),
                                        ),
                                      ).then((_) => _loadCases());
                                    }
                                  : null,
                            ),
                          ],
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _filteredCases.length,
                          itemBuilder: (context, index) {
                            final offence = _filteredCases[index];
                            final hasPhoto = offence.photoPath != null &&
                                offence.photoPath!.isNotEmpty &&
                                File(offence.photoPath!).existsSync();

                            return AppCard(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: EdgeInsets.zero,
                              onTap: () => _showCaseDetails(offence),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (hasPhoto)
                                    ClipRRect(
                                      borderRadius:
                                          const BorderRadius.vertical(top: Radius.circular(14)),
                                      child: Image.file(
                                        File(offence.photoPath!),
                                        height: 150,
                                        width: double.infinity,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  Padding(
                                    padding: const EdgeInsets.all(14),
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
                                            if (offence.contactInfo != null &&
                                                offence.contactInfo!.isNotEmpty)
                                              TextButton.icon(
                                                onPressed: () {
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
                                                  padding: const EdgeInsets.symmetric(
                                                      horizontal: 8, vertical: 4),
                                                  minimumSize: Size.zero,
                                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                                ),
                                                icon: const Icon(Icons.sms_outlined, size: 14),
                                                label: const Text('SMS',
                                                    style: TextStyle(fontSize: 12)),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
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
