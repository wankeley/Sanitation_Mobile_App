import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/user_model.dart';
import '../models/inspection_model.dart';
import '../services/database_helper.dart';
import '../theme/app_theme.dart';

class SupervisorAssignmentScreen extends StatefulWidget {
  const SupervisorAssignmentScreen({super.key});

  @override
  State<SupervisorAssignmentScreen> createState() =>
      _SupervisorAssignmentScreenState();
}

class _SupervisorAssignmentScreenState
    extends State<SupervisorAssignmentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _premisesNameController = TextEditingController();
  final _addressController = TextEditingController();
  final _findingsController = TextEditingController();
  List<User> _officers = [];
  User? _selectedOfficer;
  bool _isLoading = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadOfficers();
  }

  @override
  void dispose() {
    _premisesNameController.dispose();
    _addressController.dispose();
    _findingsController.dispose();
    super.dispose();
  }

  Future<void> _loadOfficers() async {
    try {
      final officers = await DatabaseHelper.instance.getOfficers();
      if (mounted) {
        setState(() {
          _officers = officers;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _assignInspection() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedOfficer == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please select an officer'),
          backgroundColor: AppTheme.errorColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final inspection = SanitationInspection(
        premisesName: _premisesNameController.text.trim(),
        address: _addressController.text.trim(),
        latitude: 5.6037,
        longitude: -0.1870,
        inspectionDateTime: DateTime.now(),
        findings: _findingsController.text.trim().isNotEmpty
            ? _findingsController.text.trim()
            : 'Inspection pending',
        photoPaths: [],
        inspectorId: _selectedOfficer!.id ?? '',
        status: 'PLANNED',
      );

      await DatabaseHelper.instance.insertInspection(inspection);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_outline, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Text(
                  'Inspection assigned to ${_selectedOfficer!.fullName}',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                ),
              ],
            ),
            backgroundColor: AppTheme.successColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: CustomScrollView(
        slivers: [
          // ── Gradient App Bar ──
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            elevation: 0,
            backgroundColor: const Color(0xFFE65100),
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xFFFF9800),
                      Color(0xFFF57C00),
                      Color(0xFFE65100),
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
                          color: Colors.white.withOpacity(0.08),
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
                          color: Colors.white.withOpacity(0.05),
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
                        child: const Icon(Icons.assignment_ind_rounded,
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
                              '📋 TASK ASSIGNMENT',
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
                            'Assign Inspection',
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
                            'Create a new inspection task',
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
            child: _isLoading
                ? const Padding(
                    padding: EdgeInsets.only(top: 100),
                    child: Center(
                        child: CircularProgressIndicator(
                            color: Color(0xFFFF9800))),
                  )
                : Padding(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          // ── Premises Section ──
                          _buildSectionCard(
                            title: 'Premises Details',
                            subtitle: 'Location to be inspected',
                            icon: Icons.location_on_rounded,
                            iconColor: const Color(0xFFFF9800),
                            children: [
                              _buildModernField(
                                controller: _premisesNameController,
                                label: 'Premises Name',
                                hint: 'e.g. Makola Market',
                                icon: Icons.business_rounded,
                                validator: (v) =>
                                    v == null || v.isEmpty ? 'Required' : null,
                              ),
                              const SizedBox(height: 14),
                              _buildModernField(
                                controller: _addressController,
                                label: 'Address',
                                hint: 'e.g. Accra, Greater Accra',
                                icon: Icons.place_rounded,
                                validator: (v) =>
                                    v == null || v.isEmpty ? 'Required' : null,
                              ),
                              const SizedBox(height: 14),
                              _buildModernField(
                                controller: _findingsController,
                                label: 'Notes / Instructions',
                                hint: 'Additional instructions for the officer',
                                icon: Icons.notes_rounded,
                                maxLines: 3,
                              ),
                            ],
                          ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.08),

                          const SizedBox(height: 16),

                          // ── Officer Selection ──
                          _buildSectionCard(
                            title: 'Assign Officer',
                            subtitle: 'Select a team member',
                            icon: Icons.person_search_rounded,
                            iconColor: const Color(0xFF1E88E5),
                            children: [
                              if (_officers.isEmpty)
                                Container(
                                  padding: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    color: AppTheme.errorColor.withOpacity(0.06),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.warning_amber_rounded,
                                          color: AppTheme.errorColor),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          'No officers found. Please add officers first.',
                                          style: GoogleFonts.poppins(
                                            fontSize: 13,
                                            color: AppTheme.errorColor,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                ..._officers.map((officer) {
                                  final isSelected =
                                      _selectedOfficer?.id == officer.id;
                                  final roleColor =
                                      officer.role == UserRole.OFFICER
                                          ? const Color(0xFF1E88E5)
                                          : const Color(0xFF7B1FA2);
                                  final initials = officer.fullName
                                      .split(' ')
                                      .take(2)
                                      .map((w) =>
                                          w.isNotEmpty ? w[0].toUpperCase() : '')
                                      .join();

                                  return GestureDetector(
                                    onTap: () =>
                                        setState(() => _selectedOfficer = officer),
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 200),
                                      margin: const EdgeInsets.only(bottom: 10),
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? const Color(0xFF1E88E5)
                                                .withOpacity(0.06)
                                            : const Color(0xFFF8F9FC),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: isSelected
                                              ? const Color(0xFF1E88E5)
                                              : Colors.grey.shade200,
                                          width: isSelected ? 2 : 1,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 42,
                                            height: 42,
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                colors: [
                                                  roleColor,
                                                  roleColor.withOpacity(0.7),
                                                ],
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Center(
                                              child: Text(
                                                initials,
                                                style: GoogleFonts.poppins(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w800,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  officer.fullName,
                                                  style: GoogleFonts.poppins(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w600,
                                                    color: AppTheme.darkSurface,
                                                  ),
                                                ),
                                                Text(
                                                  officer.role
                                                      .toString()
                                                      .split('.')
                                                      .last,
                                                  style: GoogleFonts.poppins(
                                                    fontSize: 11,
                                                    color: roleColor,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          AnimatedContainer(
                                            duration:
                                                const Duration(milliseconds: 200),
                                            width: 24,
                                            height: 24,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: isSelected
                                                  ? const Color(0xFF1E88E5)
                                                  : Colors.transparent,
                                              border: Border.all(
                                                color: isSelected
                                                    ? const Color(0xFF1E88E5)
                                                    : Colors.grey.shade300,
                                                width: 2,
                                              ),
                                            ),
                                            child: isSelected
                                                ? const Icon(Icons.check,
                                                    color: Colors.white, size: 14)
                                                : null,
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }),
                            ],
                          )
                              .animate(delay: 150.ms)
                              .fadeIn(duration: 400.ms)
                              .slideY(begin: 0.08),

                          const SizedBox(height: 24),

                          // ── Submit Button ──
                          SizedBox(
                            width: double.infinity,
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFFFF9800), Color(0xFFE65100)],
                                ),
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        const Color(0xFFE65100).withOpacity(0.3),
                                    blurRadius: 16,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap:
                                      _isSubmitting ? null : _assignInspection,
                                  borderRadius: BorderRadius.circular(16),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 18),
                                    child: _isSubmitting
                                        ? const Center(
                                            child: SizedBox(
                                              width: 24,
                                              height: 24,
                                              child:
                                                  CircularProgressIndicator(
                                                strokeWidth: 2.5,
                                                color: Colors.white,
                                              ),
                                            ),
                                          )
                                        : Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              const Icon(
                                                  Icons
                                                      .assignment_turned_in_rounded,
                                                  color: Colors.white,
                                                  size: 22),
                                              const SizedBox(width: 10),
                                              Text(
                                                'Assign Inspection',
                                                style: GoogleFonts.poppins(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w700,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ],
                                          ),
                                  ),
                                ),
                              ),
                            ),
                          )
                              .animate(delay: 300.ms)
                              .fadeIn(duration: 400.ms)
                              .slideY(begin: 0.08),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: iconColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: iconColor, size: 20),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.darkSurface,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 18),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildModernField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      validator: validator,
      style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w500),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon:
            maxLines == 1 ? Icon(icon, color: AppTheme.primaryColor, size: 20) : null,
        filled: true,
        fillColor: const Color(0xFFF8F9FC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade200, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFFF9800), width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppTheme.errorColor, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        labelStyle: GoogleFonts.poppins(
          color: Colors.grey.shade600,
          fontSize: 13,
        ),
        hintStyle: GoogleFonts.poppins(
          color: Colors.grey.shade400,
          fontSize: 13,
        ),
      ),
    );
  }
}
