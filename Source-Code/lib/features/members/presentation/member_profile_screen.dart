import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../shared/widgets/stat_card.dart';
import '../../../shared/widgets/status_chip.dart';
import '../data/member_repository.dart';
import '../domain/member_profile.dart';
import 'member_form_sheet.dart';

/// Detailed profile screen for a single patrol member.
class MemberProfileScreen extends StatefulWidget {
  const MemberProfileScreen({
    super.key,
    required this.member,
    required this.repository,
    required this.zones,
  });

  final MemberProfile member;
  final MemberRepository repository;
  final List<PatrolZoneOption> zones;

  @override
  State<MemberProfileScreen> createState() => _MemberProfileScreenState();
}

class _MemberProfileScreenState extends State<MemberProfileScreen> {
  late MemberProfile _member;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _member = widget.member;
  }

  Future<void> _edit() async {
    final updated = await MemberFormSheet.show(
      context,
      repository: widget.repository,
      zones: widget.zones,
      existing: _member,
    );
    if (updated != null && mounted) {
      setState(() {
        _member = updated;
        _changed = true;
      });
    }
  }

  Future<void> _confirmAndDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppTheme.cardBlueGrey,
        title: const Text('Delete Member?'),
        content: Text(
          'Are you sure you want to permanently remove ${_member.name} (${_member.id}) from SQLite?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.dangerColor),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await widget.repository.deleteMember(_member.id);
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final roleColor = switch (_member.role) {
      UserRole.admin => AppTheme.cyanSecondary,
      UserRole.leader => AppTheme.electricBlue,
      UserRole.member => AppTheme.onlineColor,
    };

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_changed);
      },
      child: Scaffold(
        backgroundColor: AppTheme.blackBackground,
        appBar: AppBar(
          title: const Text('Member Profile'),
          actions: [
            IconButton(
              tooltip: 'Edit Member',
              icon: const Icon(Icons.edit_outlined),
              onPressed: _edit,
            ),
            IconButton(
              tooltip: 'Delete Member',
              icon: const Icon(Icons.delete_outline, color: AppTheme.dangerColor),
              onPressed: _confirmAndDelete,
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: AppTheme.navyPrimary,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 34,
                      backgroundColor: roleColor.withValues(alpha: 0.2),
                      foregroundColor: roleColor,
                      child: Text(
                        _member.name.isNotEmpty ? _member.name[0].toUpperCase() : '?',
                        style: textTheme.headlineMedium?.copyWith(
                          color: roleColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _member.name,
                      style: textTheme.headlineSmall?.copyWith(
                        color: AppTheme.textWhite,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'ID: ${_member.id}',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppTheme.textLightGrey,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      alignment: WrapAlignment.center,
                      children: [
                        StatusChip(label: _member.role.label, color: roleColor),
                        StatusChip(
                          label: _member.isActive ? 'Active' : 'Inactive',
                          color: _member.isActive
                              ? AppTheme.onlineColor
                              : AppTheme.dangerColor,
                        ),
                        StatusChip(
                          label: _member.syncState.label,
                          color: _member.syncState == SyncState.synced
                              ? AppTheme.electricBlue
                              : AppTheme.offlineColor,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: StatCard(
                    label: 'Assigned Shifts',
                    value: '${_member.assignedShifts}',
                    icon: Icons.calendar_month_outlined,
                    color: AppTheme.electricBlue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatCard(
                    label: 'Attendance Rate',
                    value: _member.assignedShifts == 0
                        ? 'N/A'
                        : '${_member.attendanceRate.toStringAsFixed(0)}%',
                    icon: Icons.fact_check_outlined,
                    color: AppTheme.cyanSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  _DetailRow(icon: Icons.badge_outlined, label: 'Username', value: '@${_member.username}'),
                  const Divider(height: 1),
                  _DetailRow(icon: Icons.email_outlined, label: 'Email', value: _member.email),
                  const Divider(height: 1),
                  _DetailRow(
                    icon: Icons.phone_outlined,
                    label: 'Phone',
                    value: _member.phone ?? 'Not provided',
                  ),
                  const Divider(height: 1),
                  _DetailRow(icon: Icons.map_outlined, label: 'Area / Zone', value: _member.zoneName),
                  const Divider(height: 1),
                  _DetailRow(
                    icon: Icons.schedule_outlined,
                    label: 'Joined',
                    value: AppDateUtils.formatIsoDate(_member.createdAt),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppTheme.cyanSecondary, size: 20),
      title: Text(
        label,
        style: const TextStyle(color: AppTheme.textLightGrey, fontSize: 12),
      ),
      subtitle: Text(
        value,
        style: const TextStyle(
          color: AppTheme.textWhite,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
