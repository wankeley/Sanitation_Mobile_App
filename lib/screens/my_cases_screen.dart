import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import '../main.dart';
import '../models/offence_model.dart';
import '../services/database_helper.dart';
import '../theme/app_theme.dart';
import 'send_sms_screen.dart';

class MyCasesScreen extends StatefulWidget {
  const MyCasesScreen({super.key});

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
    _loadCases();
  }

  Future<void> _loadCases() async {
    setState(() => _isLoading = true);
    try {
      final user = Provider.of<UserProvider>(context, listen: false).currentUser;
      List<Offence> cases;

      if (user != null && user.id != null) {
        // Try to load officer-specific cases first
        cases = await DatabaseHelper.instance.getOffencesByOfficer(user.id!);
        // If no officer-specific cases, load all cases
        if (cases.isEmpty) {
          cases = await DatabaseHelper.instance.getAllOffences();
        }
      } else {
        cases = await DatabaseHelper.instance.getAllOffences();
      }

      if (mounted) {
        setState(() {
          _cases = cases;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<Offence> get _filteredCases {
    if (_filterStatus == 'ALL') return _cases;
    return _cases.where((c) => c.status == _filterStatus).toList();
  }

  int _countByStatus(String status) {
    return _cases.where((c) => c.status == status).length;
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'APPROVED':
        return const Color(0xFF43A047);
      case 'REJECTED':
        return AppTheme.errorColor;
      case 'COURT_REFERRAL':
        return const Color(0xFF7B1FA2);
      default:
        return const Color(0xFFFF9800);
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'APPROVED':
        return Icons.check_circle;
      case 'REJECTED':
        return Icons.cancel;
      case 'COURT_REFERRAL':
        return Icons.gavel;
      default:
        return Icons.pending;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        title: Text('My Cases', style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
        backgroundColor: AppTheme.primaryColor,
        elevation: 0,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: _loadCases,
        child: Column(
          children: [
            // Filter Chips
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              color: Colors.white,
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

            // Cases List
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _filteredCases.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  color: Colors.grey.withOpacity(0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.folder_open, size: 48, color: Colors.grey[400]),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No cases found',
                                style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey[600],
                                ),
                              ),
                              Text(
                                'Cases you report will appear here',
                                style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey[400]),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                          itemCount: _filteredCases.length,
                          itemBuilder: (context, index) {
                            final offence = _filteredCases[index];
                            final statusColor = _getStatusColor(offence.status);

                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                color: Colors.white,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.04),
                                    blurRadius: 12,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Column(
                                children: [
                                  // Photo (if available)
                                  if (offence.photoPath != null && File(offence.photoPath!).existsSync())
                                    ClipRRect(
                                      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                                      child: SizedBox(
                                        height: 160,
                                        width: double.infinity,
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            Image.file(
                                              File(offence.photoPath!),
                                              fit: BoxFit.cover,
                                            ),
                                            Positioned(
                                              top: 10,
                                              right: 10,
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                                decoration: BoxDecoration(
                                                  color: statusColor,
                                                  borderRadius: BorderRadius.circular(20),
                                                ),
                                                child: Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    Icon(_getStatusIcon(offence.status), color: Colors.white, size: 14),
                                                    const SizedBox(width: 4),
                                                    Text(
                                                      offence.status,
                                                      style: GoogleFonts.poppins(
                                                        fontSize: 10,
                                                        fontWeight: FontWeight.w700,
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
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
                                                style: GoogleFonts.poppins(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w700,
                                                  color: const Color(0xFF1A237E),
                                                ),
                                              ),
                                            ),
                                            if (offence.photoPath == null || !File(offence.photoPath!).existsSync())
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                decoration: BoxDecoration(
                                                  color: statusColor.withOpacity(0.1),
                                                  borderRadius: BorderRadius.circular(12),
                                                ),
                                                child: Text(
                                                  offence.status,
                                                  style: GoogleFonts.poppins(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w700,
                                                    color: statusColor,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          offence.description,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600], height: 1.4),
                                        ),
                                        const SizedBox(height: 10),
                                        Row(
                                          children: [
                                            Icon(Icons.calendar_today, size: 13, color: Colors.grey[400]),
                                            const SizedBox(width: 4),
                                            Text(
                                              DateFormat('MMM dd, yyyy HH:mm').format(offence.incidentDateTime),
                                              style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey[500]),
                                            ),
                                            const Spacer(),
                                            if (offence.contactInfo != null && offence.contactInfo!.isNotEmpty)
                                              InkWell(
                                                onTap: () {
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
                                                borderRadius: BorderRadius.circular(20),
                                                child: Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                                  decoration: BoxDecoration(
                                                    color: AppTheme.primaryColor.withOpacity(0.1),
                                                    borderRadius: BorderRadius.circular(20),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      const Icon(Icons.sms, size: 14, color: AppTheme.primaryColor),
                                                      const SizedBox(width: 4),
                                                      Text(
                                                        'SMS',
                                                        style: GoogleFonts.poppins(
                                                          fontSize: 11,
                                                          fontWeight: FontWeight.w600,
                                                          color: AppTheme.primaryColor,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ).animate(delay: (index * 80).ms).slideY(begin: 0.1, end: 0).fadeIn();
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
    final chipColor = status == 'ALL' ? AppTheme.primaryColor : _getStatusColor(status);

    return FilterChip(
      selected: isSelected,
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : const Color(0xFF37474F),
            ),
          ),
          if (count > 0) ...[
            const SizedBox(width: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: isSelected ? Colors.white.withOpacity(0.3) : chipColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '$count',
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : chipColor,
                ),
              ),
            ),
          ],
        ],
      ),
      selectedColor: chipColor,
      backgroundColor: Colors.grey[100],
      side: BorderSide.none,
      onSelected: (_) => setState(() => _filterStatus = status),
    );
  }
}
