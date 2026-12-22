import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../models/offence_model.dart';
import '../services/database_helper.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'send_sms_screen.dart';

class AllCasesScreen extends StatefulWidget {
  const AllCasesScreen({super.key});

  @override
  State<AllCasesScreen> createState() => _AllCasesScreenState();
}

class _AllCasesScreenState extends State<AllCasesScreen> {
  List<Offence> _allCases = [];
  bool _isLoading = true;
  String _filterStatus = 'ALL';
  String _searchQuery = '';
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadCases();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCases() async {
    setState(() => _isLoading = true);
    try {
      final cases = await DatabaseHelper.instance.getAllOffences();
      if (mounted) {
        setState(() {
          _allCases = cases;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<Offence> get _filteredCases {
    Iterable<Offence> cases = _allCases;
    if (_filterStatus != 'ALL') {
      cases = cases.where((c) => c.status == _filterStatus);
    }
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      cases = cases.where(
        (c) =>
            c.violatorName.toLowerCase().contains(query) ||
            c.description.toLowerCase().contains(query) ||
            (c.violatorId?.toLowerCase().contains(query) ?? false),
      );
    }
    return cases.toList();
  }

  int _countByStatus(String status) => _allCases.where((c) => c.status == status).length;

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
              const SizedBox(height: 10),
              Text(
                DateFormat('MMM dd, yyyy • HH:mm').format(offence.incidentDateTime),
                style: GoogleFonts.inter(fontSize: 12, color: AppTheme.mutedText(ctx)),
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
    final filtered = _filteredCases;

    return Scaffold(
      appBar: AppBar(title: Text('All Offences (${_allCases.length})')),
      body: RefreshIndicator(
        onRefresh: _loadCases,
        color: AppTheme.primaryColor,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              decoration: BoxDecoration(
                color: AppTheme.cardBg(context),
                border: Border(bottom: BorderSide(color: AppTheme.border(context))),
              ),
              child: Column(
                children: [
                  TextField(
                    controller: _searchController,
                    onTapOutside: (_) => FocusScope.of(context).unfocus(),
                    onChanged: (v) => setState(() => _searchQuery = v.trim()),
                    decoration: InputDecoration(
                      hintText: 'Search by name, ID, or description...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterChip('All', 'ALL', _allCases.length),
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
                ],
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
                  : filtered.isEmpty
                      ? ListView(
                          children: [
                            const SizedBox(height: 60),
                            EmptyStateView(
                              icon: Icons.search_off_rounded,
                              title: 'No cases found',
                              subtitle: _searchQuery.isNotEmpty
                                  ? 'Try adjusting your search or filter.'
                                  : 'Reported offences will appear here.',
                            ),
                          ],
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final offence = filtered[index];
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
                                        height: 140,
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
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    offence.violatorName,
                                                    style: GoogleFonts.inter(
                                                      fontSize: 15,
                                                      fontWeight: FontWeight.w700,
                                                      color: AppTheme.primaryText(context),
                                                    ),
                                                  ),
                                                  if (offence.violatorId != null &&
                                                      offence.violatorId!.isNotEmpty)
                                                    Text(
                                                      'ID: ${offence.violatorId}',
                                                      style: GoogleFonts.inter(
                                                        fontSize: 11.5,
                                                        color: AppTheme.mutedText(context),
                                                      ),
                                                    ),
                                                ],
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
                                            Icon(Icons.chevron_right_rounded,
                                                size: 18, color: AppTheme.mutedText(context)),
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
