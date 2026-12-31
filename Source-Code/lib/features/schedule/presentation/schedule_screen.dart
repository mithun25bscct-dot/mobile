import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../members/data/member_repository.dart';
import '../../members/domain/member_profile.dart';
import '../data/schedule_repository.dart';
import '../domain/patrol_shift.dart';

/// Patrol Scheduling screen with SQLite-backed **fair duty balancing** across
/// total assignments, night shifts, weekend shifts, and completed shifts.
class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({
    super.key,
    required this.currentUserId,
    this.scheduleRepository,
    this.memberRepository,
  });

  final String currentUserId;
  final ScheduleRepository? scheduleRepository;
  final MemberRepository? memberRepository;

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  late final ScheduleRepository _scheduleRepo;
  late final MemberRepository _memberRepo;

  List<MemberDutyBalance> _balances = [];
  List<PatrolShift> _shifts = [];
  List<PatrolZoneOption> _zones = [];
  String _statusFilter = 'all';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _scheduleRepo = widget.scheduleRepository ?? ScheduleRepository();
    _memberRepo = widget.memberRepository ?? MemberRepository();
    _load();
  }

  Future<void> _load() async {
    final balances = await _scheduleRepo.getMemberDutyBalances();
    final shifts = await _scheduleRepo.getShifts(statusFilter: _statusFilter);
    final zones = await _memberRepo.getZones();
    if (!mounted) return;
    setState(() {
      _balances = balances;
      _shifts = shifts;
      _zones = zones;
      _loading = false;
    });
  }

  Future<void> _openCreateShiftSheet() async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardBlueGrey,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _CreateShiftSheet(
        scheduleRepository: _scheduleRepo,
        zones: _zones,
        balances: _balances,
        leaderId: widget.currentUserId,
      ),
    );
    if (created == true && mounted) {
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Balanced patrol shift saved to SQLite.')),
      );
    }
  }

  Future<void> _markCompleted(PatrolShift shift) async {
    await _scheduleRepo.updateShiftStatus(shift.id, 'completed');
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppTheme.blackBackground,
      appBar: AppBar(
        title: const Text('Patrol Schedule & Balance'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.electricBlue,
        foregroundColor: AppTheme.textWhite,
        onPressed: _zones.isEmpty ? null : _openCreateShiftSheet,
        icon: const Icon(Icons.balance_rounded),
        label: const Text('New Balanced Shift'),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.cyanSecondary),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
                children: [
                  // Per-Member Duty Balance Board
                  Text(
                    'Fair Duty Balance Board',
                    style: textTheme.titleMedium?.copyWith(
                      color: AppTheme.textWhite,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Lower score = recommended next (Assignment 1.0 • Night 1.5 • Weekend 1.5 • Completed 0.5)',
                    style: textTheme.labelSmall?.copyWith(
                      color: AppTheme.textLightGrey,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: _balances.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(16),
                            child: Text('No patrol members available.'),
                          )
                        : Column(
                            children: [
                              for (var i = 0; i < _balances.length; i++) ...[
                                if (i > 0) const Divider(height: 1),
                                _BalanceRow(
                                  balance: _balances[i],
                                  isNextRecommended: i == 0,
                                ),
                              ],
                            ],
                          ),
                  ),
                  const SizedBox(height: 20),

                  // Status Filters
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final entry in const [
                          ('all', 'All'),
                          ('scheduled', 'Scheduled'),
                          ('active', 'Active'),
                          ('completed', 'Completed'),
                        ])
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(entry.$2),
                              selected: _statusFilter == entry.$1,
                              onSelected: (_) {
                                setState(() => _statusFilter = entry.$1);
                                _load();
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  if (_shifts.isEmpty)
                    const EmptyState(
                      icon: Icons.event_busy_outlined,
                      title: 'No shifts found',
                      subtitle: 'Create a balanced patrol shift using the button below.',
                    )
                  else
                    for (final shift in _shifts) ...[
                      _ShiftCard(
                        shift: shift,
                        onComplete: shift.status == 'completed'
                            ? null
                            : () => _markCompleted(shift),
                      ),
                      const SizedBox(height: 10),
                    ],
                ],
              ),
            ),
    );
  }
}

class _BalanceRow extends StatelessWidget {
  const _BalanceRow({
    required this.balance,
    required this.isNextRecommended,
  });

  final MemberDutyBalance balance;
  final bool isNextRecommended;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: isNextRecommended
            ? AppTheme.cyanSecondary.withValues(alpha: 0.2)
            : AppTheme.navyPrimary,
        foregroundColor:
            isNextRecommended ? AppTheme.cyanSecondary : AppTheme.textWhite,
        child: Text(
          balance.name.isNotEmpty ? balance.name[0].toUpperCase() : '?',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              balance.name,
              style: const TextStyle(
                color: AppTheme.textWhite,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (isNextRecommended)
            const StatusChip(
              label: 'Next Up',
              color: AppTheme.cyanSecondary,
            ),
        ],
      ),
      subtitle: Text(
        'Total: ${balance.totalAssigned}  •  Night: ${balance.nightShifts}  •  Weekend: ${balance.weekendShifts}  •  Done: ${balance.completedShifts}',
        style: const TextStyle(color: AppTheme.textLightGrey, fontSize: 12),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            balance.fairnessScore.toStringAsFixed(1),
            style: const TextStyle(
              color: AppTheme.electricBlue,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          const Text(
            'score',
            style: TextStyle(color: AppTheme.textLightGrey, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _ShiftCard extends StatelessWidget {
  const _ShiftCard({
    required this.shift,
    this.onComplete,
  });

  final PatrolShift shift;
  final VoidCallback? onComplete;

  @override
  Widget build(BuildContext context) {
    final statusColor = switch (shift.status) {
      'completed' => AppTheme.onlineColor,
      'active' => AppTheme.cyanSecondary,
      'cancelled' => AppTheme.dangerColor,
      _ => AppTheme.electricBlue,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    shift.title,
                    style: const TextStyle(
                      color: AppTheme.textWhite,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
                StatusChip(label: shift.status.toUpperCase(), color: statusColor),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${shift.zoneName} • ${shift.date} (${shift.startTime}–${shift.endTime})',
              style: const TextStyle(color: AppTheme.textLightGrey, fontSize: 13),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (shift.isNightShift)
                  const StatusChip(
                    label: 'Night Shift',
                    color: AppTheme.electricBlue,
                    icon: Icons.nightlight_round,
                  ),
                if (shift.isWeekendShift)
                  const StatusChip(
                    label: 'Weekend',
                    color: AppTheme.cyanSecondary,
                    icon: Icons.weekend_outlined,
                  ),
                StatusChip(
                  label: shift.syncState == SyncState.synced ? 'Synced' : 'Pending Sync',
                  color: shift.syncState == SyncState.synced
                      ? AppTheme.onlineColor
                      : AppTheme.offlineColor,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    shift.assignedMemberNames.isEmpty
                        ? 'Unassigned'
                        : 'Team: ${shift.assignedMemberNames.join(', ')}',
                    style: const TextStyle(color: AppTheme.textWhite, fontSize: 12),
                  ),
                ),
                if (onComplete != null)
                  TextButton.icon(
                    onPressed: onComplete,
                    icon: const Icon(Icons.check_circle_outline, size: 16),
                    label: const Text('Complete'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CreateShiftSheet extends StatefulWidget {
  const _CreateShiftSheet({
    required this.scheduleRepository,
    required this.zones,
    required this.balances,
    required this.leaderId,
  });

  final ScheduleRepository scheduleRepository;
  final List<PatrolZoneOption> zones;
  final List<MemberDutyBalance> balances;
  final String leaderId;

  @override
  State<_CreateShiftSheet> createState() => _CreateShiftSheetState();
}

class _CreateShiftSheetState extends State<_CreateShiftSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController(text: 'Balanced Watch Shift');
  final _notesCtrl = TextEditingController();
  late String _zoneId;
  late String _dateStr;
  String _startTime = '22:00';
  String _endTime = '01:00';
  final Set<String> _selectedMemberIds = {};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _zoneId = widget.zones.first.id;
    _dateStr = AppDateUtils.formatIsoDate(DateTime.now());
    _autoAssignFairest();
  }

  Future<void> _autoAssignFairest() async {
    final recommended = await widget.scheduleRepository.recommendBalancedMembers(
      count: 2,
      date: _dateStr,
      startTime: _startTime,
    );
    if (!mounted) return;
    setState(() {
      _selectedMemberIds
        ..clear()
        ..addAll(recommended.map((m) => m.memberId));
    });
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedMemberIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least 1 patrol member.')),
      );
      return;
    }
    setState(() => _saving = true);
    await widget.scheduleRepository.createShift(
      title: _titleCtrl.text,
      zoneId: _zoneId,
      leaderId: widget.leaderId,
      date: _dateStr,
      startTime: _startTime,
      endTime: _endTime,
      memberIds: _selectedMemberIds.toList(),
      notes: _notesCtrl.text,
    );
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'New Balanced Shift',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppTheme.textWhite,
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _titleCtrl,
                decoration: const InputDecoration(labelText: 'Shift Title'),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Enter a shift title' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _zoneId,
                decoration: const InputDecoration(labelText: 'Zone / Area'),
                items: widget.zones
                    .map((z) => DropdownMenuItem(value: z.id, child: Text(z.name)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _zoneId = v);
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _startTime,
                      decoration: const InputDecoration(labelText: 'Start'),
                      items: const [
                        DropdownMenuItem(value: '06:00', child: Text('06:00 (Morning)')),
                        DropdownMenuItem(value: '14:00', child: Text('14:00 (Afternoon)')),
                        DropdownMenuItem(value: '18:00', child: Text('18:00 (Evening)')),
                        DropdownMenuItem(value: '22:00', child: Text('22:00 (Night)')),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          setState(() {
                            _startTime = v;
                            _endTime = v == '22:00' ? '01:00' : '21:00';
                          });
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.tonalIcon(
                    onPressed: _autoAssignFairest,
                    icon: const Icon(Icons.auto_awesome, size: 18),
                    label: const Text('Auto-Balance'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Assigned Members (${_selectedMemberIds.length})',
                style: const TextStyle(
                  color: AppTheme.textLightGrey,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: widget.balances.map((b) {
                  final selected = _selectedMemberIds.contains(b.memberId);
                  return FilterChip(
                    label: Text('${b.name} (${b.fairnessScore.toStringAsFixed(1)})'),
                    selected: selected,
                    onSelected: (on) {
                      setState(() {
                        if (on) {
                          _selectedMemberIds.add(b.memberId);
                        } else {
                          _selectedMemberIds.remove(b.memberId);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.save_outlined),
                label: Text(_saving ? 'Saving...' : 'Save Balanced Shift'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
