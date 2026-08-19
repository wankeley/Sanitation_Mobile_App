import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';

class SendSMSScreen extends StatefulWidget {
  final String recipientName;
  final String recipientPhone;
  final String? caseDescription;

  const SendSMSScreen({
    super.key,
    required this.recipientName,
    required this.recipientPhone,
    this.caseDescription,
  });

  @override
  State<SendSMSScreen> createState() => _SendSMSScreenState();
}

class _SendSMSScreenState extends State<SendSMSScreen> {
  final _messageController = TextEditingController();
  String _selectedTemplate = 'custom';

  final Map<String, String> _templates = {
    'custom': '',
    'warning': 'Dear {name}, this is an official notice from the Sanitation Monitoring Unit regarding a sanitation violation observed at your premises. Please take immediate corrective action to avoid further penalties.',
    'follow_up': 'Dear {name}, this is a follow-up regarding the sanitation offence reported on your premises. Kindly provide an update on the corrective measures taken.',
    'court_notice': 'Dear {name}, you are hereby notified that your sanitation case has been referred to court. Please contact the Sanitation Monitoring Unit for further details.',
    'compliance': 'Dear {name}, we are pleased to inform you that your premises have been found compliant after the recent inspection. Thank you for your cooperation.',
  };

  @override
  void initState() {
    super.initState();
    _messageController.text = '';
  }

  void _onTemplateSelected(String key) {
    setState(() {
      _selectedTemplate = key;
      if (key != 'custom') {
        _messageController.text = _templates[key]!.replaceAll('{name}', widget.recipientName);
      } else {
        _messageController.text = '';
      }
    });
  }

  Future<void> _sendSMS() async {
    if (_messageController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please enter a message'),
          backgroundColor: AppTheme.errorColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    final Uri smsUri = Uri(
      scheme: 'sms',
      path: widget.recipientPhone,
      queryParameters: {'body': _messageController.text},
    );

    if (await canLaunchUrl(smsUri)) {
      await launchUrl(smsUri);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Could not launch SMS app'),
            backgroundColor: AppTheme.errorColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        title: Text('Send SMS', style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
        backgroundColor: AppTheme.primaryColor,
        elevation: 0,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Recipient Card
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.person, color: AppTheme.primaryColor, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.recipientName,
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1A237E),
                          ),
                        ),
                        Row(
                          children: [
                            Icon(Icons.phone, size: 14, color: Colors.grey[500]),
                            const SizedBox(width: 4),
                            Text(
                              widget.recipientPhone,
                              style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey[600]),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ).animate().slideY(begin: 0.1, end: 0).fadeIn(),

            const SizedBox(height: 20),

            // Template Selection
            Text(
              'Message Template',
              style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700, color: const Color(0xFF1A237E)),
            ),
            const SizedBox(height: 10),

            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildTemplateChip('Custom', 'custom'),
                  const SizedBox(width: 8),
                  _buildTemplateChip('Warning', 'warning'),
                  const SizedBox(width: 8),
                  _buildTemplateChip('Follow-up', 'follow_up'),
                  const SizedBox(width: 8),
                  _buildTemplateChip('Court Notice', 'court_notice'),
                  const SizedBox(width: 8),
                  _buildTemplateChip('Compliance', 'compliance'),
                ],
              ),
            ).animate(delay: 100.ms).slideY(begin: 0.1, end: 0).fadeIn(),

            const SizedBox(height: 20),

            // Message Input
            Text(
              'Message',
              style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700, color: const Color(0xFF1A237E)),
            ),
            const SizedBox(height: 10),

            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: TextFormField(
                controller: _messageController,
                maxLines: 6,
                decoration: InputDecoration(
                  hintText: 'Type your message here...',
                  hintStyle: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[400]),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.all(16),
                ),
                style: GoogleFonts.poppins(fontSize: 14),
              ),
            ).animate(delay: 200.ms).slideY(begin: 0.1, end: 0).fadeIn(),

            const SizedBox(height: 24),

            // Character Count
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                '${_messageController.text.length} characters',
                style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[500]),
              ),
            ),

            const SizedBox(height: 16),

            // Send Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: _sendSMS,
                icon: const Icon(Icons.send_rounded, size: 20),
                label: Text(
                  'Send SMS',
                  style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 4,
                  shadowColor: AppTheme.primaryColor.withOpacity(0.4),
                ),
              ),
            ).animate(delay: 300.ms).slideY(begin: 0.1, end: 0).fadeIn(),
          ],
        ),
      ),
    );
  }

  Widget _buildTemplateChip(String label, String key) {
    final isSelected = _selectedTemplate == key;
    return ChoiceChip(
      label: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isSelected ? Colors.white : const Color(0xFF37474F),
        ),
      ),
      selected: isSelected,
      selectedColor: AppTheme.primaryColor,
      backgroundColor: Colors.white,
      side: BorderSide(color: isSelected ? AppTheme.primaryColor : Colors.grey[300]!),
      onSelected: (_) => _onTemplateSelected(key),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }
}
