import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../members/data/member_repository.dart';
import '../../members/domain/member_profile.dart';
import '../data/shift_config_repository.dart';
import '../domain/shift_slot_config.dart';

/// Admin configuration screen for **Morning**, **Evening**, and **Night** shifts:
/// start time, duration (auto-computes end time), required member count, and
/// allowed overlap areas (zones).
class ShiftConfigScreen extends StatefulWidget {
  const ShiftConfigScreen({
    super.key,
    this.configRepository,
    this.memberRepository,
  });

  final ShiftConfigRepository? configRepository;
  final MemberRepository? memberRepository;

  @override
  State<ShiftConfigScreen> createState() => _ShiftConfigScreenState();
}

class _ShiftConfigScreenState extends State<ShiftConfigScreen> {
  late final ShiftConfigRepository _configRepo;
  late final MemberRepository _memberRepo;

  List<ShiftSlotConfig> _configs = [];
  List<PatrolZoneOption> _zones = [];
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _configRepo = widget.configRepository ?? ShiftConfigRepository();
    _memberRepo = widget.memberRepository ?? MemberRepository();
    _load();
  }

  Future<void> _load() async {
    final configs = await _configRepo.getConfigs();
    final zones = await _memberRepo.getZones();
    if (!mounted) return;
    setState(() {
      _configs = configs;
      _zones = zones;
      _loading = false;
    });
  }

  void _updateLocal(int index, ShiftSlotConfig updated) {
    setState(() => _configs[index] = updated);
  }

  Future<void> _pickStartTime(int index) async {
    final cfg = _configs[index];
    final parts = cfg.startTime.split(':');
    final initial = TimeOfDay(
      hour: parts.isNotEmpty ? (int.tryParse(parts[0]) ?? 6) : 6,
      minute: parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;
    final formatted =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    _updateLocal(index, cfg.copyWith(startTime: formatted));
  }

  Future<void> _saveAll() async {
    if (_saving) return;
    setState(() => _saving = true);
    for (final cfg in _configs) {
      await _configRepo.saveConfig(cfg);
    }
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Shift rules saved to SQLite (shift_configs).'),
      ),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppTheme.blackBackground,
      appBar: AppBar(
        title: const Text('Shift Rules & Overlaps'),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.cyanSecondary),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                Text(
                  'Configure Morning, Evening, and Night shifts. These rules prefill new balanced schedules and persist inside SQLite.',
                  style: textTheme.bodySmall?.copyWith(color: AppTheme.textLightGrey),
                ),
                const SizedBox(height: 16),
                for (var i = 0; i < _configs.length; i++) ...[
                  _ShiftConfigCard(
                    config: _configs[i],
                    zones: _zones,
                    onPickStart: () => _pickStartTime(i),
                    onChanged: (updated) => _updateLocal(i, updated),
                  ),
                  const SizedBox(height: 14),
                ],
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: _saving ? null : _saveAll,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(_saving ? 'Saving...' : 'Save All Shift Rules'),
                ),
              ],
            ),
    );
  }
}

class _ShiftConfigCard extends StatelessWidget {
  const _ShiftConfigCard({
    required this.config,
    required this.zones,
    required this.onPickStart,
    required this.onChanged,
  });

  final ShiftSlotConfig config;
  final List<PatrolZoneOption> zones;
  final VoidCallback onPickStart;
  final ValueChanged<ShiftSlotConfig> onChanged;

  IconData get _icon => switch (config.slotKey) {
        'morning' => Icons.wb_sunny_outlined,
        'evening' => Icons.wb_twilight_rounded,
        _ => Icons.nightlight_round,
      };

  Color get _accent => switch (config.slotKey) {
        'morning' => AppTheme.onlineColor,
        'evening' => AppTheme.electricBlue,
        _ => AppTheme.cyanSecondary,
      };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(_icon, color: _accent, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    config.label,
                    style: textTheme.titleMedium?.copyWith(
                      color: AppTheme.textWhite,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                StatusChip(
                  label: '${config.startTime}–${config.endTime}',
                  color: _accent,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onPickStart,
                    icon: const Icon(Icons.schedule_outlined, size: 18),
                    label: Text('Start: ${config.startTime}'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Duration stepper
            _StepperRow(
              label: 'Duration (hours)',
              value: '${config.durationHours}h',
              onDecrement: config.durationHours > 1
                  ? () => onChanged(config.copyWith(durationHours: config.durationHours - 1))
                  : null,
              onIncrement: config.durationHours < 12
                  ? () => onChanged(config.copyWith(durationHours: config.durationHours + 1))
                  : null,
            ),
            const SizedBox(height: 6),
            // Member count stepper
            _StepperRow(
              label: 'Required Members',
              value: '${config.memberCount}',
              onDecrement: config.memberCount > 1
                  ? () => onChanged(config.copyWith(memberCount: config.memberCount - 1))
                  : null,
              onIncrement: config.memberCount < 20
                  ? () => onChanged(config.copyWith(memberCount: config.memberCount + 1))
                  : null,
            ),
            const SizedBox(height: 12),
            Text(
              'Overlap Areas (shared handover zones)',
              style: textTheme.labelMedium?.copyWith(
                color: AppTheme.textLightGrey,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            if (zones.isEmpty)
              const Text(
                'No zones configured.',
                style: TextStyle(color: AppTheme.textLightGrey, fontSize: 12),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: zones.map((zone) {
                  final selected = config.overlapAreas.contains(zone.id);
                  return FilterChip(
                    label: Text(zone.name),
                    selected: selected,
                    onSelected: (on) {
                      final next = List<String>.from(config.overlapAreas);
                      if (on && !next.contains(zone.id)) {
                        next.add(zone.id);
                      } else if (!on) {
                        next.remove(zone.id);
                      }
                      onChanged(config.copyWith(overlapAreas: next));
                    },
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.label,
    required this.value,
    this.onDecrement,
    this.onIncrement,
  });

  final String label;
  final String value;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: AppTheme.textLightGrey, fontSize: 13),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.remove_circle_outline),
          onPressed: onDecrement,
        ),
        SizedBox(
          width: 40,
          child: Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTheme.textWhite,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.add_circle_outline),
          onPressed: onIncrement,
        ),
      ],
    );
  }
}
