import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/inspection_model.dart';
import '../models/offence_model.dart';
import '../services/database_helper.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class ReportsScreen extends StatefulWidget {
  final bool embedded;

  const ReportsScreen({super.key, this.embedded = false});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _endDate = DateTime.now();

  List<SanitationInspection> _inspections = [];
  List<Offence> _offences = [];
  bool _isLoading = true;
  bool _isGenerating = false;

  int _presetDays = 30;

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

  void _applyPreset(int days) {
    final now = DateTime.now();
    setState(() {
      _presetDays = days;
      _endDate = now;
      _startDate = days == 0 ? DateTime(2020) : now.subtract(Duration(days: days));
    });
    _loadData();
  }

  Future<void> _loadData({bool silent = false}) async {
    if (!silent) setState(() => _isLoading = true);
    try {
      final offences =
          await DatabaseHelper.instance.getOffencesByDateRange(_startDate, _endDate);
      final inspections =
          await DatabaseHelper.instance.getInspectionsByDateRange(_startDate, _endDate);
      if (mounted) {
        setState(() {
          _offences = offences;
          _inspections = inspections;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _selectDate({required bool isStart}) async {
    final initial = isStart ? _startDate : _endDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked == null) return;

    setState(() {
      _presetDays = -1;
      if (isStart) {
        _startDate = picked;
        if (_endDate.isBefore(_startDate)) {
          _endDate = _startDate;
        }
      } else {
        _endDate = picked;
        if (_startDate.isAfter(_endDate)) {
          _startDate = _endDate;
        }
      }
    });
    _loadData();
  }

  Future<void> _generatePdf() async {
    setState(() => _isGenerating = true);
    try {
      final pdf = pw.Document();
      final fmt = DateFormat('yyyy-MM-dd');

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          build: (_) => [
            pw.Header(
              level: 0,
              child: pw.Text(
                'SaniTrack Sanitation Monitoring Report',
                style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
              ),
            ),
            pw.Paragraph(
              text: 'Reporting Period: ${fmt.format(_startDate)} to ${fmt.format(_endDate)}',
            ),
            pw.SizedBox(height: 12),
            pw.Header(level: 1, child: pw.Text('Executive Summary')),
            pw.Bullet(text: 'Total Inspections: ${_inspections.length}'),
            pw.Bullet(
              text:
                  'Completed Inspections: ${_inspections.where((i) => i.status == "COMPLETED").length}',
            ),
            pw.Bullet(text: 'Total Offences Recorded: ${_offences.length}'),
            pw.Bullet(
              text: 'Pending Review: ${_offences.where((o) => o.status == "PENDING").length}',
            ),
            pw.Bullet(
              text: 'Approved Cases: ${_offences.where((o) => o.status == "APPROVED").length}',
            ),
            pw.Bullet(
              text:
                  'Court Referrals: ${_offences.where((o) => o.status == "COURT_REFERRAL").length}',
            ),
            pw.SizedBox(height: 16),
            pw.Header(level: 1, child: pw.Text('Inspections Detail')),
            if (_inspections.isEmpty)
              pw.Paragraph(text: 'No inspections recorded in this date range.')
            else
              pw.TableHelper.fromTextArray(
                headers: const ['Date', 'Premises', 'Address', 'Status'],
                data: _inspections
                    .map(
                      (i) => [
                        fmt.format(i.inspectionDateTime),
                        i.premisesName,
                        i.address,
                        i.status,
                      ],
                    )
                    .toList(),
              ),
            pw.SizedBox(height: 16),
            pw.Header(level: 1, child: pw.Text('Offences Detail')),
            if (_offences.isEmpty)
              pw.Paragraph(text: 'No offences recorded in this date range.')
            else
              pw.TableHelper.fromTextArray(
                headers: const ['Date', 'Violator', 'Description', 'Status'],
                data: _offences
                    .map(
                      (o) => [
                        fmt.format(o.incidentDateTime),
                        o.violatorName,
                        o.description,
                        o.status,
                      ],
                    )
                    .toList(),
              ),
          ],
        ),
      );

      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdf.save(),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error generating PDF: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = _offences.where((o) => o.status == 'PENDING').length;
    final approvedCount = _offences.where((o) => o.status == 'APPROVED').length;
    final courtCount = _offences.where((o) => o.status == 'COURT_REFERRAL').length;
    final rejectedCount = _offences.where((o) => o.status == 'REJECTED').length;
    final completedInspections =
        _inspections.where((i) => i.status == 'COMPLETED').length;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.embedded,
        title: const Text('Reports & Analytics'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadData,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        color: AppTheme.primaryColor,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Date Range selector
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(title: 'Reporting Period'),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildPresetChip('7 Days', 7),
                        const SizedBox(width: 8),
                        _buildPresetChip('30 Days', 30),
                        const SizedBox(width: 8),
                        _buildPresetChip('90 Days', 90),
                        const SizedBox(width: 8),
                        _buildPresetChip('All Time', 0),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildDateButton(
                          label: 'Start Date',
                          date: _startDate,
                          onTap: () => _selectDate(isStart: true),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildDateButton(
                          label: 'End Date',
                          date: _endDate,
                          onTap: () => _selectDate(isStart: false),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            if (_isLoading)
              const SizedBox(
                height: 200,
                child: Center(child: CircularProgressIndicator(color: AppTheme.primaryColor)),
              )
            else ...[
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.55,
                children: [
                  MetricCard(
                    title: 'Inspections',
                    value: '${_inspections.length}',
                    icon: Icons.assignment_outlined,
                    color: AppTheme.infoColor,
                  ),
                  MetricCard(
                    title: 'Completed',
                    value: '$completedInspections',
                    icon: Icons.check_circle_outline_rounded,
                    color: AppTheme.successColor,
                  ),
                  MetricCard(
                    title: 'Offences',
                    value: '${_offences.length}',
                    icon: Icons.warning_amber_rounded,
                    color: AppTheme.errorColor,
                  ),
                  MetricCard(
                    title: 'Court Referrals',
                    value: '$courtCount',
                    icon: Icons.gavel_rounded,
                    color: AppTheme.courtColor,
                  ),
                ],
              ),

              const SizedBox(height: 16),

              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionHeader(title: 'Offences by Status'),
                    const SizedBox(height: 16),
                    if (_offences.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 28),
                        child: Center(
                          child: Text(
                            'No offences in selected date range.',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: AppTheme.secondaryText(context),
                            ),
                          ),
                        ),
                      )
                    else
                      Row(
                        children: [
                          SizedBox(
                            height: 150,
                            width: 150,
                            child: PieChart(
                              PieChartData(
                                sectionsSpace: 2,
                                centerSpaceRadius: 34,
                                sections: [
                                  if (pendingCount > 0)
                                    PieChartSectionData(
                                      value: pendingCount.toDouble(),
                                      color: AppTheme.warningColor,
                                      title: '$pendingCount',
                                      radius: 30,
                                      titleStyle: GoogleFonts.inter(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  if (approvedCount > 0)
                                    PieChartSectionData(
                                      value: approvedCount.toDouble(),
                                      color: AppTheme.successColor,
                                      title: '$approvedCount',
                                      radius: 30,
                                      titleStyle: GoogleFonts.inter(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  if (courtCount > 0)
                                    PieChartSectionData(
                                      value: courtCount.toDouble(),
                                      color: AppTheme.courtColor,
                                      title: '$courtCount',
                                      radius: 30,
                                      titleStyle: GoogleFonts.inter(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  if (rejectedCount > 0)
                                    PieChartSectionData(
                                      value: rejectedCount.toDouble(),
                                      color: AppTheme.errorColor,
                                      title: '$rejectedCount',
                                      radius: 30,
                                      titleStyle: GoogleFonts.inter(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _legendRow('Pending', pendingCount, AppTheme.warningColor),
                                const SizedBox(height: 8),
                                _legendRow('Approved', approvedCount, AppTheme.successColor),
                                const SizedBox(height: 8),
                                _legendRow('Court', courtCount, AppTheme.courtColor),
                                const SizedBox(height: 8),
                                _legendRow('Rejected', rejectedCount, AppTheme.errorColor),
                              ],
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isGenerating ? null : _generatePdf,
                  icon: _isGenerating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.picture_as_pdf_outlined, size: 20),
                  label: Text(_isGenerating ? 'Preparing PDF...' : 'Generate PDF Report'),
                ),
              ),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildPresetChip(String label, int days) {
    final selected = _presetDays == days;
    return ChoiceChip(
      selected: selected,
      showCheckmark: false,
      label: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: selected ? Colors.white : AppTheme.secondaryText(context),
        ),
      ),
      selectedColor: AppTheme.primaryColor,
      backgroundColor: AppTheme.subtleBg(context),
      side: BorderSide(
        color: selected ? AppTheme.primaryColor : AppTheme.border(context),
      ),
      onSelected: (_) => _applyPreset(days),
    );
  }

  Widget _buildDateButton({
    required String label,
    required DateTime date,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: AppTheme.subtleBg(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.border(context)),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today_outlined, size: 16, color: AppTheme.primaryColor),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.inter(
                      fontSize: 10.5,
                      color: AppTheme.mutedText(context),
                    ),
                  ),
                  Text(
                    DateFormat('MMM dd, yyyy').format(date),
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.primaryText(context),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _legendRow(String label, int count, Color color) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.inter(fontSize: 12.5, color: AppTheme.secondaryText(context)),
          ),
        ),
        Text(
          '$count',
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppTheme.primaryText(context),
          ),
        ),
      ],
    );
  }
}
