import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';
import '../models/inspection_model.dart';
import '../models/user_model.dart';
import '../services/database_helper.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class SupervisorAssignmentScreen extends StatefulWidget {
  const SupervisorAssignmentScreen({super.key});

  @override
  State<SupervisorAssignmentScreen> createState() => _SupervisorAssignmentScreenState();
}

class _SupervisorAssignmentScreenState extends State<SupervisorAssignmentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _premisesNameController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();
  final _mapController = MapController();
  LatLng _selectedLocation = const LatLng(5.5600, -0.2057);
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
    _mapController.dispose();
    _premisesNameController.dispose();
    _addressController.dispose();
    _notesController.dispose();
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
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _assignInspection() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedOfficer == null || _selectedOfficer!.id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select an officer to assign.'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final inspection = SanitationInspection(
        premisesName: _premisesNameController.text.trim(),
        address: _addressController.text.trim(),
        latitude: _selectedLocation.latitude,
        longitude: _selectedLocation.longitude,
        inspectionDateTime: DateTime.now(),
        findings: _notesController.text.trim().isNotEmpty
            ? _notesController.text.trim()
            : 'Scheduled inspection pending field visit.',
        photoPaths: const [],
        inspectorId: _selectedOfficer!.id!,
        status: 'PLANNED',
      );

      final created = await DatabaseHelper.instance.insertInspection(inspection);
      await DatabaseHelper.instance.notifyUser(
        _selectedOfficer!.id!,
        'New Inspection Assigned',
        'Please inspect ${created.premisesName} at ${created.address}.',
        'inspection_assigned',
        relatedId: created.id,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Assigned to ${_selectedOfficer!.fullName}.'),
            backgroundColor: AppTheme.successColor,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error assigning inspection: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Assign Inspection')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
          : GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => FocusScope.of(context).unfocus(),
              child: Form(
                key: _formKey,
                child: ListView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.all(16),
                children: [
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionHeader(title: 'Premises Details'),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _premisesNameController,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Premises Name',
                            hintText: 'e.g., Makola Market Block D',
                            prefixIcon: Icon(Icons.store_outlined, size: 20),
                          ),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'Premises name is required' : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _addressController,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Address',
                            hintText: 'Street, district, city',
                            prefixIcon: Icon(Icons.place_outlined, size: 20),
                          ),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'Address is required' : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _notesController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Notes / Instructions',
                            hintText: 'Optional focus areas for the officer',
                            alignLabelWithHint: true,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionHeader(title: 'Site Location'),
                        const SizedBox(height: 4),
                        Text(
                          'Tap the map to set inspection coordinates',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: AppTheme.secondaryText(context),
                          ),
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: SizedBox(
                            height: 200,
                            child: Stack(
                              children: [
                                FlutterMap(
                                  mapController: _mapController,
                                  options: MapOptions(
                                    initialCenter: _selectedLocation,
                                    initialZoom: 12.5,
                                    onTap: (_, point) =>
                                        setState(() => _selectedLocation = point),
                                  ),
                                  children: [
                                    TileLayer(
                                      urlTemplate:
                                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                      userAgentPackageName: 'com.example.sanitrack',
                                    ),
                                    MarkerLayer(
                                      markers: [
                                        Marker(
                                          point: _selectedLocation,
                                          width: 44,
                                          height: 44,
                                          child: const Icon(
                                            Icons.location_on_rounded,
                                            color: AppTheme.warningColor,
                                            size: 40,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                Positioned(
                                  top: 10,
                                  right: 10,
                                  child: Material(
                                    color: AppTheme.cardBg(context).withValues(alpha: 0.92),
                                    borderRadius: BorderRadius.circular(8),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: () =>
                                          _mapController.move(_selectedLocation, 12.5),
                                      child: Padding(
                                        padding: const EdgeInsets.all(7),
                                        child: Icon(
                                          Icons.my_location_rounded,
                                          size: 18,
                                          color: AppTheme.primaryText(context),
                                        ),
                                      ),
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

                  const SizedBox(height: 16),

                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionHeader(title: 'Select Field Officer'),
                        const SizedBox(height: 12),
                        if (_officers.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppTheme.errorColor.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'No officers found. Add field officers in Officer Directory first.',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                color: AppTheme.errorColor,
                              ),
                            ),
                          )
                        else
                          ..._officers.map((officer) {
                            final isSelected = _selectedOfficer?.id == officer.id;
                            final initials = officer.fullName
                                .split(' ')
                                .where((w) => w.isNotEmpty)
                                .take(2)
                                .map((w) => w[0].toUpperCase())
                                .join();

                            return AppCard(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              backgroundColor: isSelected
                                  ? AppTheme.primaryColor.withValues(alpha: 0.08)
                                  : AppTheme.subtleBg(context),
                              borderColor: isSelected
                                  ? AppTheme.primaryColor
                                  : AppTheme.border(context),
                              onTap: () => setState(() => _selectedOfficer = officer),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 19,
                                    backgroundColor:
                                        AppTheme.infoColor.withValues(alpha: 0.14),
                                    child: Text(
                                      initials.isNotEmpty ? initials : 'O',
                                      style: GoogleFonts.inter(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.infoColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          officer.fullName,
                                          style: GoogleFonts.inter(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: AppTheme.primaryText(context),
                                          ),
                                        ),
                                        Text(
                                          officer.patrolArea ?? officer.email,
                                          style: GoogleFonts.inter(
                                            fontSize: 12,
                                            color: AppTheme.secondaryText(context),
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    isSelected
                                        ? Icons.check_circle_rounded
                                        : Icons.radio_button_unchecked_rounded,
                                    color: isSelected
                                        ? AppTheme.primaryColor
                                        : AppTheme.mutedText(context),
                                  ),
                                ],
                              ),
                            );
                          }),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  SizedBox(
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _isSubmitting ? null : _assignInspection,
                      icon: _isSubmitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.assignment_turned_in_outlined, size: 20),
                      label: const Text('Assign & Notify Officer'),
                    ),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
              ),
            ),
    );
  }
}
