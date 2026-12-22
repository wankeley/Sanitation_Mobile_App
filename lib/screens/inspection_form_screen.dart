import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;
import '../models/inspection_model.dart';
import '../providers/app_providers.dart';
import '../services/database_helper.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class InspectionFormScreen extends StatefulWidget {
  final SanitationInspection? existingInspection;

  const InspectionFormScreen({super.key, this.existingInspection});

  @override
  State<InspectionFormScreen> createState() => _InspectionFormScreenState();
}

class _InspectionFormScreenState extends State<InspectionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _premisesController = TextEditingController();
  final _addressController = TextEditingController();
  final _findingsController = TextEditingController();
  final _mapController = MapController();

  LatLng _selectedLocation = const LatLng(5.6037, -0.1870);
  String? _assignmentBrief;
  final List<File> _newImageFiles = [];
  List<String> _existingPhotoPaths = [];
  bool _isSubmitting = false;

  bool get _isEditing => widget.existingInspection != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingInspection;
    if (existing != null) {
      _premisesController.text = existing.premisesName;
      _addressController.text = existing.address;
      if (existing.status == 'PLANNED') {
        // Keep supervisor's assignment notes separate from officer's field findings.
        if (existing.findings.trim().isNotEmpty) {
          _assignmentBrief = existing.findings.trim();
        }
      } else {
        _findingsController.text = existing.findings;
      }
      if (existing.latitude != 0.0 || existing.longitude != 0.0) {
        _selectedLocation = LatLng(existing.latitude, existing.longitude);
      }
      _existingPhotoPaths = List<String>.from(existing.photoPaths);
    }
  }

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
        setState(() => _newImageFiles.add(File(pickedFile.path)));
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

  void _appendQuickTag(String tag) {
    final currentText = _findingsController.text;
    if (!currentText.contains(tag)) {
      final next = currentText.isEmpty ? '$tag: ' : '$currentText\n$tag: ';
      _findingsController.text = next;
      _findingsController.selection = TextSelection.fromPosition(
        TextPosition(offset: next.length),
      );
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

      final allPhotos = [
        ..._existingPhotoPaths,
        ..._newImageFiles.map((f) => f.path),
      ];

      if (_isEditing) {
        final updated = widget.existingInspection!.copyWith(
          premisesName: _premisesController.text.trim(),
          address: _addressController.text.trim(),
          latitude: _selectedLocation.latitude,
          longitude: _selectedLocation.longitude,
          inspectionDateTime: DateTime.now(),
          findings: _findingsController.text.trim(),
          photoPaths: allPhotos,
          status: 'COMPLETED',
        );
        await DatabaseHelper.instance.updateInspection(updated);
        await DatabaseHelper.instance.notifyAllSupervisors(
          'Inspection Completed',
          '${updated.premisesName} was completed by ${user?.fullName ?? 'Officer'}.',
          'inspection_completed',
          relatedId: updated.id,
        );
      } else {
        final inspection = SanitationInspection(
          premisesName: _premisesController.text.trim(),
          address: _addressController.text.trim(),
          latitude: _selectedLocation.latitude,
          longitude: _selectedLocation.longitude,
          inspectionDateTime: DateTime.now(),
          findings: _findingsController.text.trim(),
          photoPaths: allPhotos,
          inspectorId: userId,
          status: 'COMPLETED',
        );
        final saved = await DatabaseHelper.instance.insertInspection(inspection);
        await DatabaseHelper.instance.notifyAllSupervisors(
          'New Inspection Submitted',
          'A sanitation inspection at ${saved.premisesName} was submitted by ${user?.fullName ?? 'Officer'}.',
          'inspection_completed',
          relatedId: saved.id,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditing
                  ? 'Inspection marked completed.'
                  : 'Inspection submitted successfully.',
            ),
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

  @override
  Widget build(BuildContext context) {
    final allPhotoCount = _existingPhotoPaths.length + _newImageFiles.length;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Complete Inspection' : 'New Inspection'),
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: Form(
          key: _formKey,
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.all(16),
            children: [
              if (_assignmentBrief != null) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.infoColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.infoColor.withValues(alpha: 0.25)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.info_outline_rounded,
                          size: 20, color: AppTheme.infoColor),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ASSIGNMENT INSTRUCTIONS',
                              style: GoogleFonts.inter(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.6,
                                color: AppTheme.infoColor,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _assignmentBrief!,
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                color: AppTheme.primaryText(context),
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(title: 'Premises Information'),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _premisesController,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Premises Name',
                      hintText: 'e.g., Makola Market Block C',
                      prefixIcon: Icon(Icons.store_outlined, size: 20),
                    ),
                    validator: (val) =>
                        (val == null || val.trim().isEmpty) ? 'Premises name is required' : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _addressController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Full Address',
                      hintText: 'Street, neighborhood, city',
                      prefixIcon: Icon(Icons.place_outlined, size: 20),
                    ),
                    validator: (val) =>
                        (val == null || val.trim().isEmpty) ? 'Address is required' : null,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(title: 'Inspection Location'),
                  const SizedBox(height: 4),
                  Text(
                    'Tap on the map to pin the exact site',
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
                              onTap: (_, point) => setState(() => _selectedLocation = point),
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
                                      color: AppTheme.primaryColor,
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
                  const SectionHeader(title: 'Inspection Findings'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildTag('Satisfactory'),
                      _buildTag('Needs Improvement'),
                      _buildTag('Non-compliant'),
                      _buildTag('Critical'),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _findingsController,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      labelText: 'Detailed Findings',
                      hintText: 'Describe hygiene conditions, waste storage, drainage...',
                      alignLabelWithHint: true,
                    ),
                    validator: (val) =>
                        (val == null || val.trim().isEmpty) ? 'Findings are required' : null,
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
                      const SectionHeader(title: 'Supporting Photos'),
                      Text(
                        'Optional',
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.mutedText(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (allPhotoCount == 0)
                    InkWell(
                      onTap: _pickImage,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 28),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppTheme.primaryColor.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.add_a_photo_outlined,
                              size: 32,
                              color: AppTheme.primaryColor,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Add Inspection Photos',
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
                          ..._existingPhotoPaths.asMap().entries.map((entry) {
                            final path = entry.value;
                            return _buildPhotoThumb(
                              path: path,
                              onRemove: () =>
                                  setState(() => _existingPhotoPaths.removeAt(entry.key)),
                            );
                          }),
                          ..._newImageFiles.asMap().entries.map((entry) {
                            final file = entry.value;
                            return _buildPhotoThumb(
                              path: file.path,
                              onRemove: () =>
                                  setState(() => _newImageFiles.removeAt(entry.key)),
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
                                  Icon(Icons.add_a_photo_outlined, color: AppTheme.primaryColor),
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
                icon: _isSubmitting
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.check_circle_outline_rounded, size: 20),
                label: Text(_isEditing ? 'Complete & Submit' : 'Submit Inspection'),
              ),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildTag(String label) {
    return ActionChip(
      label: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: AppTheme.primaryText(context),
        ),
      ),
      backgroundColor: AppTheme.subtleBg(context),
      side: BorderSide(color: AppTheme.border(context)),
      onPressed: () => _appendQuickTag(label),
    );
  }

  Widget _buildPhotoThumb({required String path, required VoidCallback onRemove}) {
    final file = File(path);
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: file.existsSync()
                ? Image.file(file, width: 104, height: 104, fit: BoxFit.cover)
                : Container(
                    width: 104,
                    height: 104,
                    color: AppTheme.subtleBg(context),
                    child: const Icon(Icons.image_not_supported_outlined),
                  ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close_rounded, color: Colors.white, size: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _mapController.dispose();
    _premisesController.dispose();
    _addressController.dispose();
    _findingsController.dispose();
    super.dispose();
  }
}
