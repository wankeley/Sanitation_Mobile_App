import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;
import '../models/offence_model.dart';
import '../providers/app_providers.dart';
import '../services/database_helper.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class OffenceReportScreen extends StatefulWidget {
  const OffenceReportScreen({super.key});

  @override
  State<OffenceReportScreen> createState() => _OffenceReportScreenState();
}

class _OffenceReportScreenState extends State<OffenceReportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _idController = TextEditingController();
  final _contactController = TextEditingController();
  final _descController = TextEditingController();
  final _mapController = MapController();

  LatLng _selectedLocation = const LatLng(5.6037, -0.1870);
  bool _locationPinned = false;
  final List<File> _imageFiles = [];
  bool _isSubmitting = false;

  Future<void> _pickImage() async {
    try {
      final source = await showModalBottomSheet<ImageSource>(
        context: context,
        builder: (ctx) => SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_outlined, color: AppTheme.primaryColor),
                title: const Text('Choose from Gallery'),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined, color: AppTheme.primaryColor),
                title: const Text('Take a Photo'),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
            ],
          ),
        ),
      );

      if (source == null) return;
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (pickedFile != null && mounted) {
        setState(() => _imageFiles.add(File(pickedFile.path)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not select photo: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _submitReport() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please complete all required fields.'),
          backgroundColor: AppTheme.warningColor,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final user = Provider.of<UserProvider>(context, listen: false).currentUser;
      String? userId = user?.id;
      if ((userId == null || userId.isEmpty) && !DatabaseHelper.instance.isDemoMode) {
        try {
          userId = Supabase.instance.client.auth.currentUser?.id;
        } catch (_) {}
      }

      if (userId == null || userId.isEmpty) {
        throw Exception('User session expired. Please sign in again.');
      }

      final offence = Offence(
        violatorName: _nameController.text.trim(),
        violatorId: _idController.text.trim().isNotEmpty ? _idController.text.trim() : null,
        contactInfo:
            _contactController.text.trim().isNotEmpty ? _contactController.text.trim() : null,
        description: _descController.text.trim(),
        incidentDateTime: DateTime.now(),
        latitude: _selectedLocation.latitude,
        longitude: _selectedLocation.longitude,
        photoPath: _imageFiles.isNotEmpty ? _imageFiles.first.path : null,
        status: 'PENDING',
        reportedBy: userId,
      );

      final saved = await DatabaseHelper.instance.insertOffence(offence);
      await DatabaseHelper.instance.notifyAllSupervisors(
        'New Offence Report',
        'A violation report against ${saved.violatorName} was filed by ${user?.fullName ?? 'Officer'}.',
        'new_offence',
        relatedId: saved.id,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Offence reported successfully.'),
            backgroundColor: AppTheme.successColor,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  int get _completedSteps {
    int count = 0;
    if (_nameController.text.trim().isNotEmpty) count++;
    if (_descController.text.trim().length >= 10) count++;
    if (_locationPinned) count++;
    if (_imageFiles.isNotEmpty) count++;
    return count;
  }

  @override
  Widget build(BuildContext context) {
    final labels = const ['Offender', 'Incident', 'Location', 'Evidence'];
    final flags = [
      _nameController.text.trim().isNotEmpty,
      _descController.text.trim().length >= 10,
      _locationPinned,
      _imageFiles.isNotEmpty,
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Report Offence')),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: Form(
          key: _formKey,
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.all(16),
          children: [
            // Compact progress bar
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              child: Column(
                children: [
                  Row(
                    children: List.generate(labels.length, (i) {
                      final done = flags[i];
                      return Expanded(
                        child: Column(
                          children: [
                            CircleAvatar(
                              radius: 13,
                              backgroundColor: done
                                  ? AppTheme.primaryColor
                                  : AppTheme.subtleBg(context),
                              child: done
                                  ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
                                  : Text(
                                      '${i + 1}',
                                      style: GoogleFonts.inter(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.secondaryText(context),
                                      ),
                                    ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              labels[i],
                              style: GoogleFonts.inter(
                                fontSize: 10.5,
                                fontWeight: done ? FontWeight.w700 : FontWeight.w500,
                                color: done
                                    ? AppTheme.primaryColor
                                    : AppTheme.mutedText(context),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$_completedSteps of 4 sections completed',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: AppTheme.mutedText(context),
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
                  const SectionHeader(title: 'Offender Details'),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _nameController,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Full Name / Business',
                      hintText: 'Enter violator name',
                      prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
                    ),
                    validator: (val) =>
                        (val == null || val.trim().isEmpty) ? 'Violator name is required' : null,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _idController,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'ID / License',
                            hintText: 'Optional',
                            prefixIcon: Icon(Icons.badge_outlined, size: 19),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _contactController,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Phone',
                            hintText: 'Optional',
                            prefixIcon: Icon(Icons.phone_outlined, size: 19),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(title: 'Incident Description'),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _descController,
                    maxLines: 4,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Details',
                      hintText: 'Describe the sanitation offence observed...',
                      alignLabelWithHint: true,
                    ),
                    validator: (val) => (val == null || val.trim().length < 10)
                        ? 'Enter at least 10 characters'
                        : null,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(title: 'Incident Location'),
                  const SizedBox(height: 4),
                  Text(
                    'Tap the map to pin the exact violation spot',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: AppTheme.secondaryText(context),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox(
                      height: 220,
                      child: Stack(
                        children: [
                          FlutterMap(
                            mapController: _mapController,
                            options: MapOptions(
                              initialCenter: _selectedLocation,
                              initialZoom: 14,
                              onTap: (_, point) => setState(() {
                                _selectedLocation = point;
                                _locationPinned = true;
                              }),
                            ),
                            children: [
                              TileLayer(
                                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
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
                                      color: AppTheme.errorColor,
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
                                onTap: () => _mapController.move(_selectedLocation, 14),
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
                          Positioned(
                            bottom: 10,
                            left: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppTheme.cardBg(context).withValues(alpha: 0.92),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppTheme.border(context)),
                              ),
                              child: Text(
                                '${_selectedLocation.latitude.toStringAsFixed(4)}, ${_selectedLocation.longitude.toStringAsFixed(4)}',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.primaryText(context),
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const SectionHeader(title: 'Photo Evidence'),
                      Text(
                        'Optional · Recommended',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.mutedText(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_imageFiles.isEmpty)
                    InkWell(
                      onTap: _pickImage,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 28),
                        decoration: BoxDecoration(
                          color: AppTheme.errorColor.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppTheme.errorColor.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.camera_alt_outlined,
                              size: 32,
                              color: AppTheme.errorColor,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Capture Evidence Photo',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.primaryText(context),
                              ),
                            ),
                            Text(
                              'Camera or photo library',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: AppTheme.secondaryText(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    SizedBox(
                      height: 108,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          ..._imageFiles.asMap().entries.map((entry) {
                            return Padding(
                              padding: const EdgeInsets.only(right: 10),
                              child: Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.file(
                                      entry.value,
                                      width: 104,
                                      height: 104,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  Positioned(
                                    top: 4,
                                    right: 4,
                                    child: GestureDetector(
                                      onTap: () =>
                                          setState(() => _imageFiles.removeAt(entry.key)),
                                      child: Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withValues(alpha: 0.6),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.close_rounded,
                                          color: Colors.white,
                                          size: 14,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                          InkWell(
                            onTap: _pickImage,
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              width: 104,
                              height: 104,
                              decoration: BoxDecoration(
                                color: AppTheme.subtleBg(context),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppTheme.border(context)),
                              ),
                              child: const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add_a_photo_outlined, color: AppTheme.errorColor),
                                  SizedBox(height: 4),
                                  Text('Add', style: TextStyle(fontSize: 12)),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _isSubmitting ? null : _submitReport,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.errorColor,
                  foregroundColor: Colors.white,
                ),
                icon: _isSubmitting
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.send_rounded, size: 19),
                label: const Text('Submit Offence Report'),
              ),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
      ),
    );
  }

  @override
  void dispose() {
    _mapController.dispose();
    _nameController.dispose();
    _idController.dispose();
    _contactController.dispose();
    _descController.dispose();
    super.dispose();
  }
}
