import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/database_helper.dart';
import '../theme/app_theme.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  DateTimeRef _startDate = DateTimeRef(DateTime.now().subtract(const Duration(days: 30)));
  DateTimeRef _endDate = DateTimeRef(DateTime.now());
  
  bool _isGenerating = false;

  Future<void> _selectDate(BuildContext context, DateTimeRef dateRef) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: dateRef.value,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != dateRef.value) {
      setState(() {
        dateRef.value = picked;
      });
    }
  }

  Future<void> _generatePdf() async {
    setState(() => _isGenerating = true);
    
    try {
      final pdf = pw.Document();
      final offences = await DatabaseHelper.instance.getOffencesByDateRange(_startDate.value, _endDate.value);
      final inspections = await DatabaseHelper.instance.getInspectionsByDateRange(_startDate.value, _endDate.value);

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          build: (context) => [
            pw.Header(
              level: 0,
              child: pw.Text('Sanitation Monitoring Report', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
            ),
            pw.Paragraph(
              text: 'Date Range: ${DateFormat('yyyy-MM-dd').format(_startDate.value)} to ${DateFormat('yyyy-MM-dd').format(_endDate.value)}',
            ),
            pw.SizedBox(height: 20),
            
            pw.Header(level: 1, child: pw.Text('Summary')),
            pw.Text('Total Inspections: ${inspections.length}'),
            pw.Text('Total Offences Recorded: ${offences.length}'),
            pw.Text('Approved Cases: ${offences.where((o) => o.status == "APPROVED").length}'),
            
            pw.SizedBox(height: 20),
            pw.Header(level: 1, child: pw.Text('Offences Detail')),
            pw.TableHelper.fromTextArray(
              headers: ['Date', 'Violator', 'Description', 'Status'],
              data: offences.map((o) => [
                DateFormat('yyyy-MM-dd').format(o.incidentDateTime),
                o.violatorName,
                o.description,
                o.status
              ]).toList(),
            ),
          ],
        ),
      );

      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdf.save(),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error generating PDF: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isGenerating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surfaceColor,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        title: Text(
          'Generate Reports',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
        ),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.description, color: Colors.white, size: 28),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Sanitation Report Generator',
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Generate detailed PDF reports of inspections and offences',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ).animate().slideY(begin: 0.2, end: 0).fadeIn(),
            const SizedBox(height: 24),

            // Date Range Card
            Text(
              'Select Date Range',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppTheme.darkSurface,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    InkWell(
                      onTap: () => _selectDate(context, _startDate),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppTheme.primaryColor.withOpacity(0.5)),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.calendar_today, color: AppTheme.primaryColor),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Start Date',
                                  style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600]),
                                ),
                                Text(
                                  DateFormat('MMM dd, yyyy').format(_startDate.value),
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.primaryColor,
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            Icon(Icons.arrow_forward, color: AppTheme.primaryColor),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: () => _selectDate(context, _endDate),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppTheme.primaryColor.withOpacity(0.5)),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.calendar_today, color: AppTheme.primaryColor),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'End Date',
                                  style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600]),
                                ),
                                Text(
                                  DateFormat('MMM dd, yyyy').format(_endDate.value),
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.primaryColor,
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            Icon(Icons.arrow_forward, color: AppTheme.primaryColor),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ).animate(delay: 100.ms).slideY(begin: 0.2, end: 0).fadeIn(),

            const SizedBox(height: 32),

            // Generate Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: _isGenerating
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const CircularProgressIndicator(color: AppTheme.primaryColor),
                          const SizedBox(height: 8),
                          Text(
                            'Generating PDF...',
                            style: GoogleFonts.poppins(color: Colors.grey[600]),
                          ),
                        ],
                      ),
                    )
                  : ElevatedButton.icon(
                      onPressed: _generatePdf,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        elevation: 2,
                      ),
                      icon: const Icon(Icons.picture_as_pdf),
                      label: Text(
                        'Generate PDF Report',
                        style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                    ),
            ).animate(delay: 200.ms).slideY(begin: 0.2, end: 0).fadeIn(),
          ],
        ),
      ),
    );
  }
}

class DateTimeRef {
  DateTime value;
  DateTimeRef(this.value);
}
