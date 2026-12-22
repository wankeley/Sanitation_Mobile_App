import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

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
    'warning':
        'Dear {name}, this is an official notice from the Sanitation Monitoring Unit regarding a sanitation violation observed at your premises. Please take immediate corrective action to avoid further penalties.',
    'follow_up':
        'Dear {name}, this is a follow-up regarding the sanitation offence reported at your premises. Kindly provide an update on the corrective measures taken.',
    'court_notice':
        'Dear {name}, you are hereby notified that your sanitation case has been referred to court. Please contact the Sanitation Monitoring Unit for further details.',
    'compliance':
        'Dear {name}, your premises have been found compliant following the recent sanitation inspection. Thank you for your cooperation.',
  };

  void _onTemplateSelected(String key) {
    setState(() {
      _selectedTemplate = key;
      _messageController.text = key == 'custom'
          ? ''
          : _templates[key]!.replaceAll('{name}', widget.recipientName);
      _messageController.selection = TextSelection.fromPosition(
        TextPosition(offset: _messageController.text.length),
      );
    });
  }

  Future<void> _sendSMS() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a message before sending.'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    // Encode spaces as %20 (not '+') for clean compatibility with iOS Messages.
    final cleanPhone = widget.recipientPhone.replaceAll(RegExp(r'[^\d+]'), '');
    final smsUri = Uri(
      scheme: 'sms',
      path: cleanPhone,
      query: 'body=${Uri.encodeComponent(text)}',
    );

    try {
      final launched = await launchUrl(smsUri, mode: LaunchMode.externalApplication);
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open the Messages app on this device.'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('SMS is not available on this device or simulator.'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Send SMS Notice')),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(16),
        children: [
          AppCard(
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.person_outline_rounded, color: AppTheme.primaryColor),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.recipientName,
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryText(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(Icons.phone_outlined, size: 13, color: AppTheme.mutedText(context)),
                          const SizedBox(width: 4),
                          Text(
                            widget.recipientPhone,
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: AppTheme.secondaryText(context),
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

          const SizedBox(height: 20),
          const SectionHeader(title: 'Message Template'),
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
          ),

          const SizedBox(height: 20),
          const SectionHeader(title: 'Message'),
          const SizedBox(height: 10),

          TextFormField(
            controller: _messageController,
            maxLines: 6,
            style: GoogleFonts.inter(fontSize: 14, color: AppTheme.primaryText(context)),
            decoration: const InputDecoration(
              hintText: 'Type your official notice here...',
              alignLabelWithHint: true,
            ),
          ),

          const SizedBox(height: 8),

          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _messageController,
            builder: (context, value, _) {
              final count = value.text.length;
              return Align(
                alignment: Alignment.centerRight,
                child: Text(
                  '$count ${count == 1 ? 'character' : 'characters'}',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppTheme.mutedText(context),
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 20),

          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _sendSMS,
              icon: const Icon(Icons.send_rounded, size: 19),
              label: const Text('Open in Messages'),
            ),
          ),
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
        style: GoogleFonts.inter(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: isSelected ? Colors.white : AppTheme.secondaryText(context),
        ),
      ),
      selected: isSelected,
      selectedColor: AppTheme.primaryColor,
      backgroundColor: AppTheme.cardBg(context),
      side: BorderSide(
        color: isSelected ? AppTheme.primaryColor : AppTheme.border(context),
      ),
      showCheckmark: false,
      onSelected: (_) => _onTemplateSelected(key),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }
}
