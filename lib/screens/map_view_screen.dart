import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import '../models/inspection_model.dart';
import '../models/offence_model.dart';
import '../services/database_helper.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class MapViewScreen extends StatefulWidget {
  final bool embedded;

  const MapViewScreen({super.key, this.embedded = false});

  @override
  State<MapViewScreen> createState() => _MapViewScreenState();
}

class _MapViewScreenState extends State<MapViewScreen> {
  final LatLng _defaultCenter = const LatLng(5.5600, -0.2057);
  List<SanitationInspection> _inspections = [];
  List<Offence> _offences = [];
  String _filterType = 'ALL';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    DatabaseHelper.instance.dataRevision.addListener(_onDataChanged);
    _loadData();
  }

  @override
  void dispose() {
    DatabaseHelper.instance.dataRevision.removeListener(_onDataChanged);
    super.dispose();
  }

  void _onDataChanged() {
    _loadData(silent: true);
  }

  Future<void> _loadData({bool silent = false}) async {
    if (!silent) setState(() => _isLoading = true);
    try {
      final inspections = await DatabaseHelper.instance.getInspections();
      final offences = await DatabaseHelper.instance.getAllOffences();

      if (mounted) {
        setState(() {
          _inspections = inspections;
          _offences = offences;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<Marker> _buildMarkers() {
    final markers = <Marker>[];

    if (_filterType == 'ALL' || _filterType == 'INSPECTIONS') {
      for (final inspection in _inspections) {
        markers.add(
          Marker(
            point: LatLng(inspection.latitude, inspection.longitude),
            width: 40,
            height: 40,
            child: GestureDetector(
              onTap: () => _showInspectionDetails(inspection),
              child: Container(
                decoration: BoxDecoration(
                  color: AppTheme.infoColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2.5),
                  boxShadow: const [
                    BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 3)),
                  ],
                ),
                child: const Icon(Icons.assignment_rounded, color: Colors.white, size: 18),
              ),
            ),
          ),
        );
      }
    }

    if (_filterType == 'ALL' || _filterType == 'OFFENCES') {
      for (final offence in _offences) {
        markers.add(
          Marker(
            point: LatLng(offence.latitude, offence.longitude),
            width: 40,
            height: 40,
            child: GestureDetector(
              onTap: () => _showOffenceDetails(offence),
              child: Container(
                decoration: BoxDecoration(
                  color: AppTheme.errorColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2.5),
                  boxShadow: const [
                    BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 3)),
                  ],
                ),
                child: const Icon(Icons.warning_rounded, color: Colors.white, size: 18),
              ),
            ),
          ),
        );
      }
    }

    return markers;
  }

  void _showInspectionDetails(SanitationInspection inspection) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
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
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        inspection.premisesName,
                        style: GoogleFonts.inter(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryText(ctx),
                        ),
                      ),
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
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.subtleBg(ctx),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                inspection.findings,
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  color: AppTheme.primaryText(ctx),
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showOffenceDetails(Offence offence) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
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
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        offence.violatorName,
                        style: GoogleFonts.inter(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryText(ctx),
                        ),
                      ),
                      Text(
                        DateFormat('MMM dd, yyyy • HH:mm').format(offence.incidentDateTime),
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
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.subtleBg(ctx),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                offence.description,
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  color: AppTheme.primaryText(ctx),
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final markers = _buildMarkers();

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.embedded,
        title: const Text('Sanitation Map'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadData,
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.cardBg(context),
              border: Border(bottom: BorderSide(color: AppTheme.border(context))),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _buildFilterButton(
                    'All',
                    'ALL',
                    _inspections.length + _offences.length,
                    AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildFilterButton(
                    'Inspections',
                    'INSPECTIONS',
                    _inspections.length,
                    AppTheme.infoColor,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildFilterButton(
                    'Offences',
                    'OFFENCES',
                    _offences.length,
                    AppTheme.errorColor,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
                : Stack(
                    children: [
                      FlutterMap(
                        options: MapOptions(
                          initialCenter: _defaultCenter,
                          initialZoom: 12.2,
                        ),
                        children: [
                          TileLayer(
                            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.example.sanitrack',
                          ),
                          MarkerLayer(markers: markers),
                        ],
                      ),
                      Positioned(
                        bottom: 16,
                        left: 16,
                        child: AppCard(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          radius: 12,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _legendDot(AppTheme.infoColor, 'Inspection'),
                              const SizedBox(width: 12),
                              _legendDot(AppTheme.errorColor, 'Offence'),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterButton(String label, String value, int count, Color color) {
    final selected = _filterType == value;
    return InkWell(
      onTap: () => setState(() => _filterType = value),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: selected ? color : AppTheme.subtleBg(context),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : color,
              ),
            ),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : AppTheme.secondaryText(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppTheme.primaryText(context),
          ),
        ),
      ],
    );
  }
}
