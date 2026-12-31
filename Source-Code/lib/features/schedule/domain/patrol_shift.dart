import '../../../core/constants/app_constants.dart';

/// Returns true when a shift's `startTime` (`HH:mm`) falls in night watch hours
/// (20:00–04:59).
bool isNightStartTime(String startTime) {
  final parts = startTime.split(':');
  final hour = parts.isNotEmpty ? (int.tryParse(parts[0]) ?? 0) : 0;
  return hour >= 20 || hour < 5;
}

/// Returns true when `dateStr` (`YYYY-MM-DD`) falls on Saturday or Sunday.
bool isWeekendDate(String dateStr) {
  final parsed = DateTime.tryParse(dateStr);
  if (parsed == null) return false;
  return parsed.weekday == DateTime.saturday || parsed.weekday == DateTime.sunday;
}

/// Per-member fairness metrics aggregated directly from SQLite.
class MemberDutyBalance {
  const MemberDutyBalance({
    required this.memberId,
    required this.name,
    required this.role,
    required this.zoneName,
    required this.totalAssigned,
    required this.nightShifts,
    required this.weekendShifts,
    required this.completedShifts,
  });

  final String memberId;
  final String name;
  final UserRole role;
  final String zoneName;
  final int totalAssigned;
  final int nightShifts;
  final int weekendShifts;
  final int completedShifts;

  /// Weighted workload score used for fair rotation (**lower = assign next**).
  ///
  /// Weights emphasize night and weekend burden alongside total assignments
  /// and completed shifts.
  double get fairnessScore =>
      (totalAssigned * 1.0) +
      (nightShifts * 1.5) +
      (weekendShifts * 1.5) +
      (completedShifts * 0.5);

  /// Calculates the effective score when choosing candidates for a specific shift
  /// (giving extra preference to members with fewer night/weekend shifts when
  /// the target shift is a night or weekend duty).
  double scoreForShift({required bool isNight, required bool isWeekend}) {
    var score = fairnessScore;
    if (isNight) score += nightShifts * 1.5;
    if (isWeekend) score += weekendShifts * 1.5;
    return score;
  }

  factory MemberDutyBalance.fromMap(Map<String, Object?> map) {
    return MemberDutyBalance(
      memberId: map['id'] as String,
      name: map['name'] as String,
      role: UserRole.fromValue(map['role'] as String),
      zoneName: (map['zone_name'] as String?) ?? 'Unassigned',
      totalAssigned: (map['total_assigned'] as int?) ?? 0,
      nightShifts: (map['night_shifts'] as int?) ?? 0,
      weekendShifts: (map['weekend_shifts'] as int?) ?? 0,
      completedShifts: (map['completed_shifts'] as int?) ?? 0,
    );
  }
}

/// Patrol shift schedule entity stored in SQLite `shifts` + `shift_members`.
class PatrolShift {
  const PatrolShift({
    required this.id,
    required this.title,
    required this.zoneId,
    required this.zoneName,
    required this.leaderId,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.status,
    this.notes,
    this.syncState = SyncState.synced,
    this.assignedMemberIds = const [],
    this.assignedMemberNames = const [],
  });

  final String id;
  final String title;
  final String zoneId;
  final String zoneName;
  final String leaderId;
  final String date;
  final String startTime;
  final String endTime;
  final String status;
  final String? notes;
  final SyncState syncState;
  final List<String> assignedMemberIds;
  final List<String> assignedMemberNames;

  bool get isNightShift => isNightStartTime(startTime);
  bool get isWeekendShift => isWeekendDate(date);
}
