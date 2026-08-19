import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import '../models/offence_model.dart';
import '../models/app_notification_model.dart';
import '../services/database_helper.dart';
import '../theme/app_theme.dart';

class PendingApprovalsScreen extends StatefulWidget {
  const PendingApprovalsScreen({super.key});

  @override
  State<PendingApprovalsScreen> createState() => _PendingApprovalsScreenState();
}

class _PendingApprovalsScreenState extends State<PendingApprovalsScreen> {
  List<Offence> _cases = [];
  bool _isLoading = true;
  String _filterStatus = 'ALL';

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
        return Icons.check_circle_rounded;
      case 'REJECTED':
        return Icons.cancel_rounded;
      case 'COURT_REFERRAL':
        return Icons.gavel_rounded;
      default:
        return Icons.hourglass_top_rounded;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'COURT_REFERRAL':
        return 'Court';
      default:
        return status[0] + status.substring(1).toLowerCase();
    }
  }

  Future<void> _updateStatus(Offence offence, String newStatus) async {
    try {
      if (offence.id != null) {
        await DatabaseHelper.instance.updateOffenceStatus(offence.id!, newStatus);
      }

      // Notify the reporting officer
      if (offence.reportedBy != null) {
        final notification = AppNotification(
          forUserId: offence.reportedBy!,
          title: 'Case ${_statusLabel(newStatus)}',
          message:
              'Your case against ${offence.violatorName} has been ${newStatus.toLowerCase()}.',
          type: 'case_update',
          createdAt: DateTime.now(),
        );
        await DatabaseHelper.instance.insertNotification(notification);
      }

      _loadCases();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(_getStatusIcon(newStatus),
                    color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Case ${_statusLabel(newStatus).toLowerCase()} successfully',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
            backgroundColor: _getStatusColor(newStatus),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppTheme.errorColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _showActionDialog(Offence offence) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.all(24),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag handle
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),

              // Case header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          _getStatusColor(offence.status),
                          _getStatusColor(offence.status).withOpacity(0.7),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(_getStatusIcon(offence.status),
                        color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          offence.violatorName,
                          style: GoogleFonts.poppins(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.darkSurface,
                          ),
                        ),
                        Text(
                          'Status: ${_statusLabel(offence.status)}',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: _getStatusColor(offence.status),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Description
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F9FC),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Description',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.grey.shade500,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      offence.description,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: Colors.grey.shade700,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Action buttons — only show for PENDING cases
              if (offence.status == 'PENDING') ...[
                _buildActionButton(
                  icon: Icons.check_circle_rounded,
                  label: 'Approve Case',
                  color: const Color(0xFF43A047),
                  onTap: () {
                    Navigator.pop(context);
                    _updateStatus(offence, 'APPROVED');
                  },
                ),
                const SizedBox(height: 10),
                _buildActionButton(
                  icon: Icons.cancel_rounded,
                  label: 'Reject Case',
                  color: AppTheme.errorColor,
                  onTap: () {
                    Navigator.pop(context);
                    _updateStatus(offence, 'REJECTED');
                  },
                ),
                const SizedBox(height: 10),
                _buildActionButton(
                  icon: Icons.gavel_rounded,
                  label: 'Refer to Court',
                  color: const Color(0xFF7B1FA2),
                  onTap: () {
                    Navigator.pop(context);
                    _updateStatus(offence, 'COURT_REFERRAL');
                  },
                ),
              ] else ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _getStatusColor(offence.status).withOpacity(0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _getStatusColor(offence.status).withOpacity(0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(_getStatusIcon(offence.status),
                          color: _getStatusColor(offence.status)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'This case has been ${_statusLabel(offence.status).toLowerCase()}',
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: _getStatusColor(offence.status),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: RefreshIndicator(
        onRefresh: _loadCases,
        color: AppTheme.primaryColor,
        child: CustomScrollView(
          slivers: [
            // ── Gradient App Bar ──
            SliverAppBar(
              expandedHeight: 200,
              pinned: true,
              elevation: 0,
              backgroundColor: const Color(0xFF2E7D32),
              foregroundColor: Colors.white,
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFF43A047),
                        Color(0xFF2E7D32),
                        Color(0xFF1B5E20),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        right: -40,
                        top: -20,
                        child: Container(
                          width: 180,
                          height: 180,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withOpacity(0.06),
                          ),
                        ),
                      ),
                      Positioned(
                        left: -20,
                        bottom: -30,
                        child: Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withOpacity(0.04),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 24,
                        bottom: 24,
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(Icons.fact_check_rounded,
                              color: Colors.white, size: 32),
                        ),
                      ),
                      Positioned(
                        left: 20,
                        bottom: 24,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '⚖️ CASE MANAGEMENT',
                                style: GoogleFonts.poppins(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Case Approvals',
                              style: GoogleFonts.poppins(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: -0.5,
                                height: 1.1,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${_cases.length} total cases',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                color: Colors.white.withOpacity(0.8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // ── Body ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                child: Column(
                  children: [
                    // ── Stats Row ──
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildStatPill('Pending',
                              _countByStatus('PENDING'), const Color(0xFFFF9800)),
                          const SizedBox(width: 8),
                          _buildStatPill('Approved',
                              _countByStatus('APPROVED'), const Color(0xFF43A047)),
                          const SizedBox(width: 8),
                          _buildStatPill('Rejected',
                              _countByStatus('REJECTED'), AppTheme.errorColor),
                          const SizedBox(width: 8),
                          _buildStatPill('Court',
                              _countByStatus('COURT_REFERRAL'), const Color(0xFF7B1FA2)),
                        ],
                      ),
                    )
                        .animate()
                        .fadeIn(duration: 400.ms)
                        .slideY(begin: -0.1),

                    const SizedBox(height: 16),

                    // ── Filter Chips ──
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildFilterChip('ALL', 'All', _cases.length),
                          const SizedBox(width: 8),
                          _buildFilterChip('PENDING', 'Pending',
                              _countByStatus('PENDING')),
                          const SizedBox(width: 8),
                          _buildFilterChip('APPROVED', 'Approved',
                              _countByStatus('APPROVED')),
                          const SizedBox(width: 8),
                          _buildFilterChip('REJECTED', 'Rejected',
                              _countByStatus('REJECTED')),
                          const SizedBox(width: 8),
                          _buildFilterChip('COURT_REFERRAL', 'Court',
                              _countByStatus('COURT_REFERRAL')),
                        ],
                      ),
                    ).animate().fadeIn(duration: 400.ms, delay: 100.ms),

                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),

            // ── Case List ──
            _isLoading
                ? const SliverFillRemaining(
                    child: Center(
                        child: CircularProgressIndicator(
                            color: Color(0xFF43A047))),
                  )
                : _filteredCases.isEmpty
                    ? SliverFillRemaining(
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  color:
                                      const Color(0xFF43A047).withOpacity(0.08),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                    Icons.folder_open_rounded,
                                    size: 56,
                                    color: Color(0xFF43A047)),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No cases found',
                                style: GoogleFonts.poppins(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.darkSurface,
                                ),
                              ),
                              Text(
                                'Try a different filter',
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final offence = _filteredCases[index];
                              final statusColor =
                                  _getStatusColor(offence.status);

                              return GestureDetector(
                                onTap: () => _showActionDialog(offence),
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                        color: Colors.grey.shade100),
                                    boxShadow: [
                                      BoxShadow(
                                        color: statusColor.withOpacity(0.06),
                                        blurRadius: 16,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // Photo
                                      if (offence.photoPath != null &&
                                          File(offence.photoPath!)
                                              .existsSync())
                                        ClipRRect(
                                          borderRadius:
                                              const BorderRadius.vertical(
                                                  top: Radius.circular(20)),
                                          child: SizedBox(
                                            height: 140,
                                            width: double.infinity,
                                            child: Stack(
                                              fit: StackFit.expand,
                                              children: [
                                                Image.file(
                                                  File(offence.photoPath!),
                                                  fit: BoxFit.cover,
                                                ),
                                                // Gradient overlay
                                                Positioned(
                                                  bottom: 0,
                                                  left: 0,
                                                  right: 0,
                                                  child: Container(
                                                    height: 50,
                                                    decoration: BoxDecoration(
                                                      gradient:
                                                          LinearGradient(
                                                        begin: Alignment
                                                            .topCenter,
                                                        end: Alignment
                                                            .bottomCenter,
                                                        colors: [
                                                          Colors.transparent,
                                                          Colors.black
                                                              .withOpacity(
                                                                  0.3),
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                // Status badge on photo
                                                Positioned(
                                                  top: 10,
                                                  right: 10,
                                                  child: Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 10,
                                                        vertical: 5),
                                                    decoration: BoxDecoration(
                                                      color: statusColor,
                                                      borderRadius:
                                                          BorderRadius
                                                              .circular(10),
                                                      boxShadow: [
                                                        BoxShadow(
                                                          color: statusColor
                                                              .withOpacity(
                                                                  0.4),
                                                          blurRadius: 8,
                                                        ),
                                                      ],
                                                    ),
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Icon(
                                                          _getStatusIcon(
                                                              offence.status),
                                                          color: Colors.white,
                                                          size: 12,
                                                        ),
                                                        const SizedBox(
                                                            width: 4),
                                                        Text(
                                                          _statusLabel(
                                                              offence.status),
                                                          style: GoogleFonts
                                                              .poppins(
                                                            fontSize: 10,
                                                            fontWeight:
                                                                FontWeight
                                                                    .w700,
                                                            color:
                                                                Colors.white,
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
                                        padding: const EdgeInsets.all(16),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Container(
                                                  padding:
                                                      const EdgeInsets.all(8),
                                                  decoration: BoxDecoration(
                                                    color: statusColor
                                                        .withOpacity(0.1),
                                                    borderRadius:
                                                        BorderRadius
                                                            .circular(10),
                                                  ),
                                                  child: Icon(
                                                    Icons
                                                        .person_outline_rounded,
                                                    color: statusColor,
                                                    size: 18,
                                                  ),
                                                ),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        offence.violatorName,
                                                        style: GoogleFonts
                                                            .poppins(
                                                          fontSize: 15,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color: AppTheme
                                                              .darkSurface,
                                                        ),
                                                      ),
                                                      if (offence
                                                                  .violatorId !=
                                                              null &&
                                                          offence.violatorId!
                                                              .isNotEmpty)
                                                        Text(
                                                          'ID: ${offence.violatorId}',
                                                          style: GoogleFonts
                                                              .poppins(
                                                            fontSize: 11,
                                                            color: Colors.grey
                                                                .shade500,
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                                // Status badge (no photo)
                                                if (offence.photoPath ==
                                                        null ||
                                                    !File(offence.photoPath!)
                                                        .existsSync())
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 8,
                                                        vertical: 4),
                                                    decoration: BoxDecoration(
                                                      color: statusColor
                                                          .withOpacity(0.1),
                                                      borderRadius:
                                                          BorderRadius
                                                              .circular(8),
                                                    ),
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Icon(
                                                          _getStatusIcon(
                                                              offence.status),
                                                          color: statusColor,
                                                          size: 12,
                                                        ),
                                                        const SizedBox(
                                                            width: 3),
                                                        Text(
                                                          _statusLabel(
                                                              offence.status),
                                                          style: GoogleFonts
                                                              .poppins(
                                                            fontSize: 10,
                                                            fontWeight:
                                                                FontWeight
                                                                    .w700,
                                                            color:
                                                                statusColor,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                              ],
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              offence.description,
                                              maxLines: 2,
                                              overflow:
                                                  TextOverflow.ellipsis,
                                              style: GoogleFonts.poppins(
                                                fontSize: 12,
                                                color: Colors.grey.shade600,
                                                height: 1.5,
                                              ),
                                            ),
                                            const SizedBox(height: 10),
                                            Row(
                                              children: [
                                                Icon(
                                                    Icons
                                                        .calendar_today_rounded,
                                                    size: 13,
                                                    color:
                                                        Colors.grey.shade400),
                                                const SizedBox(width: 4),
                                                Text(
                                                  DateFormat(
                                                          'MMM dd, yyyy • HH:mm')
                                                      .format(offence
                                                          .incidentDateTime),
                                                  style: GoogleFonts.poppins(
                                                    fontSize: 11,
                                                    color:
                                                        Colors.grey.shade500,
                                                  ),
                                                ),
                                                const Spacer(),
                                                if (offence.status ==
                                                    'PENDING')
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 10,
                                                        vertical: 5),
                                                    decoration: BoxDecoration(
                                                      gradient: AppTheme
                                                          .primaryGradient,
                                                      borderRadius:
                                                          BorderRadius
                                                              .circular(10),
                                                    ),
                                                    child: Text(
                                                      'Review →',
                                                      style:
                                                          GoogleFonts.poppins(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: Colors.white,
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
                                ),
                              )
                                  .animate(delay: (index * 80).ms)
                                  .fadeIn()
                                  .slideY(begin: 0.08);
                            },
                            childCount: _filteredCases.length,
                          ),
                        ),
                      ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatPill(String label, int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.15)),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$count',
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String value, String label, int count) {
    final isSelected = _filterStatus == value;
    final chipColor =
        value == 'ALL' ? AppTheme.primaryColor : _getStatusColor(value);

    return GestureDetector(
      onTap: () => setState(() => _filterStatus = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? chipColor : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? chipColor : Colors.grey.shade200,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: chipColor.withOpacity(0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : Colors.grey.shade700,
              ),
            ),
            if (count > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: isSelected
                      ? Colors.white.withOpacity(0.25)
                      : chipColor.withOpacity(0.1),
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
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 10),
                Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
