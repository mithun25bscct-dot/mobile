/// Admin-configurable shift slot template stored in SQLite `shift_configs`.
class ShiftSlotConfig {
  const ShiftSlotConfig({
    required this.slotKey,
    required this.label,
    required this.startTime,
    required this.durationHours,
    required this.memberCount,
    this.overlapAreas = const [],
    required this.updatedAt,
  });

  /// `morning` | `evening` | `night`
  final String slotKey;
  final String label;

  /// 24-hour `HH:mm` format.
  final String startTime;
  final int durationHours;
  final int memberCount;

  /// Zone IDs permitted to overlap for handover/backup coverage during this slot.
  final List<String> overlapAreas;
  final DateTime updatedAt;

  /// Automatically computed end time wrapping cleanly past midnight.
  String get endTime {
    final parts = startTime.split(':');
    final startHour = parts.isNotEmpty ? (int.tryParse(parts[0]) ?? 0) : 0;
    final startMin = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
    final totalMinutes = ((startHour * 60 + startMin) + (durationHours * 60)) % (24 * 60);
    final endHour = (totalMinutes ~/ 60).toString().padLeft(2, '0');
    final endMin = (totalMinutes % 60).toString().padLeft(2, '0');
    return '$endHour:$endMin';
  }

  ShiftSlotConfig copyWith({
    String? startTime,
    int? durationHours,
    int? memberCount,
    List<String>? overlapAreas,
    DateTime? updatedAt,
  }) {
    return ShiftSlotConfig(
      slotKey: slotKey,
      label: label,
      startTime: startTime ?? this.startTime,
      durationHours: durationHours ?? this.durationHours,
      memberCount: memberCount ?? this.memberCount,
      overlapAreas: overlapAreas ?? this.overlapAreas,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory ShiftSlotConfig.fromMap(Map<String, Object?> map) {
    final rawOverlap = (map['overlap_areas'] as String? ?? '').trim();
    return ShiftSlotConfig(
      slotKey: map['slot_key'] as String,
      label: map['label'] as String,
      startTime: map['start_time'] as String,
      durationHours: map['duration_hours'] as int,
      memberCount: map['member_count'] as int,
      overlapAreas: rawOverlap.isEmpty
          ? const []
          : rawOverlap.split(',').where((e) => e.trim().isNotEmpty).toList(),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  Map<String, Object?> toMap() => {
        'slot_key': slotKey,
        'label': label,
        'start_time': startTime,
        'duration_hours': durationHours,
        'member_count': memberCount,
        'overlap_areas': overlapAreas.join(','),
        'updated_at': updatedAt.toIso8601String(),
      };
}
