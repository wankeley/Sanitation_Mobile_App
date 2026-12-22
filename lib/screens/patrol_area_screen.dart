import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../models/inspection_model.dart';
import '../providers/app_providers.dart';
import '../services/database_helper.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'inspection_form_screen.dart';

class PatrolAreaScreen extends StatefulWidget {
  final bool embedded;

  const PatrolAreaScreen({super.key, this.embedded = false});

  @override
  State<PatrolAreaScreen> createState() => _PatrolAreaScreenState();
}

class _PatrolAreaScreenState extends State<PatrolAreaScreen> {
  final LatLng _defaultCenter = const LatLng(5.5600, -0.2057);
  List<SanitationInspection> _assignedInspections = [];
  bool _isLoading = true;
  bool _showList = false;

  @override
  void initState() {
    super.initState();
    _loadAssignedInspections();
  }

  Future<void> _loadAssignedInspections() async {
    setState(() => _isLoading = true);
    try {
      final user = Provider.of<UserProvider>(context, listen: false).currentUser;
      final inspections = (user?.id != null && user!.id!.isNotEmpty)
          ? await DatabaseHelper.instance.getInspectionsByOfficer(user.id!)
          : <SanitationInspection>[];
      if (mounted) {
        setState(() {
          _assignedInspections = inspections;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _startInspection(SanitationInspection inspection) async {
    if (inspection.id == null) return;
    try {
      await DatabaseHelper.instance.updateInspectionStatus(inspection.id!, 'IN_PROGRESS');
      await _loadAssignedInspections();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Inspection marked in progress.'),
            backgroundColor: AppTheme.infoColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not update status: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  void _openCompleteInspection(SanitationInspection inspection) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => InspectionFormScreen(existingInspection: inspection),
      ),
    ).then((_) => _loadAssignedInspections());
  }

  void _showInspectionDetails(SanitationInspection inspection) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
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
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          inspection.premisesName,
                          style: GoogleFonts.inter(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryText(ctx),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          inspection.address,
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            color: AppTheme.secondaryText(ctx),
                          ),
                        ),
                      ],
                    ),
                  ),
                  StatusBadge(status: inspection.status),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.calendar_today_outlined, size: 13, color: AppTheme.mutedText(ctx)),
                  const SizedBox(width: 6),
                  Text(
                    DateFormat('MMM dd, yyyy • HH:mm').format(inspection.inspectionDateTime),
                    style: GoogleFonts.inter(fontSize: 12, color: AppTheme.secondaryText(ctx)),
                  ),
                ],
              ),
              if (inspection.findings.isNotEmpty) ...[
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
                        'NOTES / FINDINGS',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: AppTheme.mutedText(ctx),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        inspection.findings,
                        style: GoogleFonts.inter(
                          fontSize: 13.5,
                          color: AppTheme.primaryText(ctx),
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (inspection.status != 'COMPLETED') ...[
                const SizedBox(height: 18),
                Row(
                  children: [
                    if (inspection.status == 'PLANNED') ...[
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _startInspection(inspection);
                          },
                          icon: const Icon(Icons.play_arrow_rounded, size: 18),
                          label: const Text('Start'),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _openCompleteInspection(inspection);
                        },
                        icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                        label: const Text('Complete Inspection'),
                      ),
                    ),
                  ],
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
    final planned = _assignedInspections.where((i) => i.status == 'PLANNED').length;
    final inProgress = _assignedInspections.where((i) => i.status == 'IN_PROGRESS').length;
    final completed = _assignedInspections.where((i) => i.status == 'COMPLETED').length;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.embedded,
        title: const Text('Patrol Area'),
        actions: [
          IconButton(
            tooltip: _showList ? 'Map View' : 'List View',
            icon: Icon(_showList ? Icons.map_outlined : Icons.list_rounded),
            onPressed: () => setState(() => _showList = !_showList),
          ),
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadAssignedInspections,
          ),
        ],
      ),
      body: Column(
        children: [
          // Stats bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.cardBg(context),
              border: Border(bottom: BorderSide(color: AppTheme.border(context))),
            ),
            child: Row(
              children: [
                _buildStatPill('Total', _assignedInspections.length, AppTheme.primaryText(context)),
                const SizedBox(width: 8),
                _buildStatPill('Planned', planned, AppTheme.warningColor),
                const SizedBox(width: 8),
                _buildStatPill('Active', inProgress, AppTheme.infoColor),
                const SizedBox(width: 8),
                _buildStatPill('Done', completed, AppTheme.successColor),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
                : _showList
                    ? _buildListView()
                    : _buildMapView(),
          ),
        ],
      ),
    );
  }

  Widget _buildStatPill(String label, int count, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700, color: color),
            ),
            Text(
              label,
              style: GoogleFonts.inter(fontSize: 10.5, color: AppTheme.secondaryText(context)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListView() {
    if (_assignedInspections.isEmpty) {
      return const EmptyStateView(
        icon: Icons.assignment_outlined,
        title: 'No inspections assigned',
        subtitle: 'Assigned patrol sites from your supervisor will appear here.',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadAssignedInspections,
      color: AppTheme.primaryColor,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _assignedInspections.length,
        itemBuilder: (context, index) {
          final inspection = _assignedInspections[index];
          return AppCard(
            margin: const EdgeInsets.only(bottom: 12),
            onTap: () => _showInspectionDetails(inspection),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.statusColor(inspection.status).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    AppTheme.statusIcon(inspection.status),
                    color: AppTheme.statusColor(inspection.status),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        inspection.premisesName,
                        style: GoogleFonts.inter(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryText(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        inspection.address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppTheme.secondaryText(context),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                StatusBadge(status: inspection.status, compact: true),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildMapView() {
    final center = _assignedInspections.isNotEmpty
        ? LatLng(_assignedInspections.first.latitude, _assignedInspections.first.longitude)
        : _defaultCenter;

    return Stack(
      children: [
        FlutterMap(
          options: MapOptions(initialCenter: center, initialZoom: 12.5),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.sanitrack',
            ),
            MarkerLayer(
              markers: _assignedInspections.map((inspection) {
                final color = AppTheme.statusColor(inspection.status);
                return Marker(
                  point: LatLng(inspection.latitude, inspection.longitude),
                  width: 44,
                  height: 44,
                  child: GestureDetector(
                    onTap: () => _showInspectionDetails(inspection),
                    child: Container(
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2.5),
                        boxShadow: const [
                          BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 3)),
                        ],
                      ),
                      child: Icon(
                        AppTheme.statusIcon(inspection.status),
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
        if (_assignedInspections.isEmpty)
          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: AppCard(
              padding: const EdgeInsets.all(14),
              child: Text(
                'No inspections assigned yet. Pull down or tap refresh after assignments are added.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(fontSize: 12.5, color: AppTheme.secondaryText(context)),
              ),
            ),
          ),
      ],
    );
  }
}
