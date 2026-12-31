import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/status_chip.dart';
import '../data/member_repository.dart';
import '../domain/member_profile.dart';
import 'member_form_sheet.dart';
import 'member_profile_screen.dart';

/// Member Management screen backed by the shared SQLite database.
///
/// Supports **Add**, **Edit**, **Delete (with confirmation)**, real-time
/// **Search by name / ID / username / area**, and **View Member Profile**.
class MembersScreen extends StatefulWidget {
  const MembersScreen({
    super.key,
    this.repository,
  });

  final MemberRepository? repository;

  @override
  State<MembersScreen> createState() => _MembersScreenState();
}

class _MembersScreenState extends State<MembersScreen> {
  late final MemberRepository _repo;
  final TextEditingController _searchCtrl = TextEditingController();

  List<MemberProfile> _members = [];
  List<PatrolZoneOption> _zones = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? MemberRepository();
    _load();
  }

  Future<void> _load([String? query]) async {
    final activeQuery = query ?? _searchCtrl.text;
    final zones = await _repo.getZones();
    final members = await _repo.searchMembers(query: activeQuery);
    if (!mounted) return;
    setState(() {
      _zones = zones;
      _members = members;
      _loading = false;
    });
  }

  Future<void> _addMember() async {
    final created = await MemberFormSheet.show(
      context,
      repository: _repo,
      zones: _zones,
    );
    if (created != null && mounted) {
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Added ${created.name} to SQLite.')),
      );
    }
  }

  Future<void> _editMember(MemberProfile member) async {
    final updated = await MemberFormSheet.show(
      context,
      repository: _repo,
      zones: _zones,
      existing: member,
    );
    if (updated != null && mounted) {
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Updated ${updated.name}.')),
      );
    }
  }

  Future<void> _deleteMemberWithConfirm(MemberProfile member) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppTheme.cardBlueGrey,
        title: const Text('Delete Member?'),
        content: Text(
          'Permanently delete ${member.name} (${member.id}) from the patrol database?',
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
    await _repo.deleteMember(member.id);
    if (!mounted) return;
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Deleted ${member.name}.')),
    );
  }

  Future<void> _openProfile(MemberProfile member) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => MemberProfileScreen(
          member: member,
          repository: _repo,
          zones: _zones,
        ),
      ),
    );
    if (changed == true && mounted) {
      await _load();
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.blackBackground,
      appBar: AppBar(
        title: Text('Members (${_members.length})'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.electricBlue,
        foregroundColor: AppTheme.textWhite,
        onPressed: _addMember,
        icon: const Icon(Icons.person_add_outlined),
        label: const Text('Add Member'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (value) => _load(value),
              decoration: InputDecoration(
                hintText: 'Search by name, ID, username, or area...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchCtrl.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _searchCtrl.clear();
                          _load('');
                        },
                      ),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: AppTheme.cyanSecondary),
                  )
                : _members.isEmpty
                    ? const EmptyState(
                        icon: Icons.person_search_outlined,
                        title: 'No matching members',
                        subtitle: 'Try searching by name, user ID, username, or patrol zone.',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 92),
                        itemCount: _members.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final member = _members[index];
                          final roleColor = switch (member.role) {
                            UserRole.admin => AppTheme.cyanSecondary,
                            UserRole.leader => AppTheme.electricBlue,
                            UserRole.member => AppTheme.onlineColor,
                          };
                          return Card(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () => _openProfile(member),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      backgroundColor: roleColor.withValues(alpha: 0.18),
                                      foregroundColor: roleColor,
                                      child: Text(
                                        member.name.isNotEmpty
                                            ? member.name[0].toUpperCase()
                                            : '?',
                                        style: const TextStyle(fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            member.name,
                                            style: const TextStyle(
                                              color: AppTheme.textWhite,
                                              fontWeight: FontWeight.w600,
                                              fontSize: 15,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${member.id} • ${member.zoneName}',
                                            style: const TextStyle(
                                              color: AppTheme.textLightGrey,
                                              fontSize: 12,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 4,
                                            children: [
                                              StatusChip(
                                                label: member.role.label,
                                                color: roleColor,
                                              ),
                                              if (!member.isActive)
                                                const StatusChip(
                                                  label: 'Inactive',
                                                  color: AppTheme.dangerColor,
                                                ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Edit',
                                      icon: const Icon(Icons.edit_outlined, size: 20),
                                      onPressed: () => _editMember(member),
                                    ),
                                    IconButton(
                                      tooltip: 'Delete',
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        size: 20,
                                        color: AppTheme.dangerColor,
                                      ),
                                      onPressed: () => _deleteMemberWithConfirm(member),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
