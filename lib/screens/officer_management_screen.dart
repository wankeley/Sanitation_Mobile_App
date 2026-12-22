import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/user_model.dart';
import '../services/database_helper.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class OfficerManagementScreen extends StatefulWidget {
  const OfficerManagementScreen({super.key});

  @override
  State<OfficerManagementScreen> createState() => _OfficerManagementScreenState();
}

class _OfficerManagementScreenState extends State<OfficerManagementScreen> {
  List<User> _members = [];
  bool _isLoading = true;
  String _filterRole = 'ALL';

  @override
  void initState() {
    super.initState();
    _loadMembers();
  }

  Future<void> _loadMembers() async {
    setState(() => _isLoading = true);
    try {
      final allUsers = await DatabaseHelper.instance.getAllUsers();
      if (mounted) {
        setState(() {
          _members = allUsers
              .where((u) => u.role == UserRole.OFFICER || u.role == UserRole.SUPERVISOR)
              .toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading team directory: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  List<User> get _filteredMembers {
    if (_filterRole == 'ALL') return _members;
    return _members.where((m) => m.role.name == _filterRole).toList();
  }

  int get _officerCount => _members.where((m) => m.role == UserRole.OFFICER).length;
  int get _supervisorCount => _members.where((m) => m.role == UserRole.SUPERVISOR).length;

  void _showMemberDialog({User? member}) {
    final isEdit = member != null;
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: member?.fullName ?? '');
    final emailController = TextEditingController(text: member?.email ?? '');
    final phoneController = TextEditingController(text: member?.phoneNumber ?? '');
    final areaController = TextEditingController(text: member?.patrolArea ?? '');
    final passwordController = TextEditingController();
    UserRole selectedRole = member?.role ?? UserRole.OFFICER;
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(isEdit ? 'Edit Team Member' : 'Add Team Member'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Full Name',
                      prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Full name is required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    enabled: !isEdit,
                    decoration: const InputDecoration(
                      labelText: 'Email Address',
                      prefixIcon: Icon(Icons.email_outlined, size: 20),
                    ),
                    validator: (v) {
                      final trimmed = v?.trim() ?? '';
                      if (trimmed.isEmpty) return 'Email is required';
                      if (!trimmed.contains('@') || !trimmed.contains('.')) {
                        return 'Enter a valid email';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Phone Number',
                      prefixIcon: Icon(Icons.phone_outlined, size: 20),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: areaController,
                    decoration: const InputDecoration(
                      labelText: 'Patrol Area',
                      prefixIcon: Icon(Icons.map_outlined, size: 20),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<UserRole>(
                    initialValue: selectedRole,
                    decoration: const InputDecoration(
                      labelText: 'Role',
                      prefixIcon: Icon(Icons.badge_outlined, size: 20),
                    ),
                    items: const [UserRole.OFFICER, UserRole.SUPERVISOR].map((role) {
                      return DropdownMenuItem<UserRole>(
                        value: role,
                        child: Text(role.displayName),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) setDialogState(() => selectedRole = value);
                    },
                  ),
                  if (!isEdit) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: passwordController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Temporary Password',
                        prefixIcon: Icon(Icons.lock_outline_rounded, size: 20),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Password is required';
                        if (v.length < 6) return 'Minimum 6 characters';
                        return null;
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => isSaving = true);
                      try {
                        final userObj = User(
                          id: member?.id,
                          fullName: nameController.text.trim(),
                          email: emailController.text.trim(),
                          phoneNumber: phoneController.text.trim(),
                          patrolArea: areaController.text.trim(),
                          password: isEdit ? null : passwordController.text,
                          role: selectedRole,
                        );
                        if (isEdit) {
                          await DatabaseHelper.instance.updateUser(userObj);
                        } else {
                          await DatabaseHelper.instance.createUser(userObj);
                        }
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                        }
                        if (mounted) {
                          await _loadMembers();
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  isEdit ? 'Member updated.' : 'Member added to directory.',
                                ),
                                backgroundColor: AppTheme.successColor,
                              ),
                            );
                          }
                        }
                      } catch (e) {
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(
                              content: Text(e.toString().replaceAll('Exception: ', '')),
                              backgroundColor: AppTheme.errorColor,
                            ),
                          );
                        }
                      } finally {
                        if (ctx.mounted) setDialogState(() => isSaving = false);
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Text(isEdit ? 'Save' : 'Create'),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      nameController.dispose();
      emailController.dispose();
      phoneController.dispose();
      areaController.dispose();
      passwordController.dispose();
    });
  }

  void _confirmDelete(User member) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Team Member'),
        content: Text('Remove ${member.fullName} from the directory?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                if (member.id == null) return;
                await DatabaseHelper.instance.deleteUser(member.id!);
                await _loadMembers();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('${member.fullName} removed.'),
                      backgroundColor: AppTheme.successColor,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Could not remove member: $e'),
                      backgroundColor: AppTheme.errorColor,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredMembers;

    return Scaffold(
      appBar: AppBar(title: const Text('Officer Directory')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showMemberDialog(),
        icon: const Icon(Icons.person_add_outlined),
        label: const Text('Add Member'),
      ),
      body: RefreshIndicator(
        onRefresh: _loadMembers,
        color: AppTheme.primaryColor,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.cardBg(context),
                border: Border(bottom: BorderSide(color: AppTheme.border(context))),
              ),
              child: Row(
                children: [
                  _buildFilterChip('All', 'ALL', _members.length),
                  const SizedBox(width: 8),
                  _buildFilterChip('Officers', 'OFFICER', _officerCount),
                  const SizedBox(width: 8),
                  _buildFilterChip('Supervisors', 'SUPERVISOR', _supervisorCount),
                ],
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
                  : filtered.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 60),
                            EmptyStateView(
                              icon: Icons.groups_outlined,
                              title: 'No team members found',
                              subtitle: 'Tap "Add Member" to add an officer or supervisor.',
                            ),
                          ],
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final member = filtered[index];
                            final isSupervisor = member.role == UserRole.SUPERVISOR;
                            final roleColor =
                                isSupervisor ? AppTheme.courtColor : AppTheme.infoColor;
                            final initials = member.fullName
                                .split(' ')
                                .where((w) => w.isNotEmpty)
                                .take(2)
                                .map((w) => w[0].toUpperCase())
                                .join();

                            return AppCard(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CircleAvatar(
                                    radius: 22,
                                    backgroundColor: roleColor.withValues(alpha: 0.14),
                                    child: Text(
                                      initials.isNotEmpty ? initials : 'U',
                                      style: GoogleFonts.inter(
                                        fontWeight: FontWeight.w700,
                                        color: roleColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                member.fullName,
                                                style: GoogleFonts.inter(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppTheme.primaryText(context),
                                                ),
                                              ),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                  horizontal: 8, vertical: 3),
                                              decoration: BoxDecoration(
                                                color: roleColor.withValues(alpha: 0.12),
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                member.role.displayName,
                                                style: GoogleFonts.inter(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: roleColor,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          member.email,
                                          style: GoogleFonts.inter(
                                            fontSize: 12.5,
                                            color: AppTheme.secondaryText(context),
                                          ),
                                        ),
                                        if (member.phoneNumber != null &&
                                            member.phoneNumber!.isNotEmpty)
                                          Text(
                                            member.phoneNumber!,
                                            style: GoogleFonts.inter(
                                              fontSize: 12,
                                              color: AppTheme.mutedText(context),
                                            ),
                                          ),
                                        if (member.patrolArea != null &&
                                            member.patrolArea!.isNotEmpty)
                                          Padding(
                                            padding: const EdgeInsets.only(top: 3),
                                            child: Row(
                                              children: [
                                                Icon(Icons.map_outlined,
                                                    size: 13, color: AppTheme.mutedText(context)),
                                                const SizedBox(width: 4),
                                                Expanded(
                                                  child: Text(
                                                    member.patrolArea!,
                                                    style: GoogleFonts.inter(
                                                      fontSize: 12,
                                                      color: AppTheme.mutedText(context),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            TextButton.icon(
                                              onPressed: () => _showMemberDialog(member: member),
                                              style: TextButton.styleFrom(
                                                padding: const EdgeInsets.symmetric(
                                                    horizontal: 8, vertical: 4),
                                                minimumSize: Size.zero,
                                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                              ),
                                              icon: const Icon(Icons.edit_outlined, size: 15),
                                              label: const Text('Edit',
                                                  style: TextStyle(fontSize: 12)),
                                            ),
                                            const SizedBox(width: 8),
                                            TextButton.icon(
                                              onPressed: () => _confirmDelete(member),
                                              style: TextButton.styleFrom(
                                                foregroundColor: AppTheme.errorColor,
                                                padding: const EdgeInsets.symmetric(
                                                    horizontal: 8, vertical: 4),
                                                minimumSize: Size.zero,
                                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                              ),
                                              icon: const Icon(Icons.delete_outline, size: 15),
                                              label: const Text('Remove',
                                                  style: TextStyle(fontSize: 12)),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String value, int count) {
    final isSelected = _filterRole == value;
    return ChoiceChip(
      selected: isSelected,
      showCheckmark: false,
      label: Text(
        '$label ($count)',
        style: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isSelected ? Colors.white : AppTheme.secondaryText(context),
        ),
      ),
      selectedColor: AppTheme.primaryColor,
      backgroundColor: AppTheme.subtleBg(context),
      side: BorderSide(
        color: isSelected ? AppTheme.primaryColor : AppTheme.border(context),
      ),
      onSelected: (_) => setState(() => _filterRole = value),
    );
  }
}
