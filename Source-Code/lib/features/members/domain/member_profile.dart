import '../../../core/constants/app_constants.dart';

/// Lightweight zone/area option read from SQLite `zones` table.
class PatrolZoneOption {
  const PatrolZoneOption({
    required this.id,
    required this.name,
    required this.riskLevel,
  });

  final String id;
  final String name;
  final String riskLevel;

  factory PatrolZoneOption.fromMap(Map<String, Object?> map) => PatrolZoneOption(
        id: map['id'] as String,
        name: map['name'] as String,
        riskLevel: map['risk_level'] as String? ?? 'low',
      );
}

/// Complete member profile with zone/area and SQLite-aggregated duty stats.
///
/// Intentionally omits `passwordHash` so secrets never leak to the UI.
class MemberProfile {
  const MemberProfile({
    required this.id,
    required this.name,
    required this.username,
    required this.email,
    required this.role,
    this.zoneId,
    required this.zoneName,
    this.phone,
    this.isActive = true,
    this.syncState = SyncState.synced,
    this.assignedShifts = 0,
    this.completedShifts = 0,
    this.presentCount = 0,
    this.attendanceRate = 0.0,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String username;
  final String email;
  final UserRole role;
  final String? zoneId;
  final String zoneName;
  final String? phone;
  final bool isActive;
  final SyncState syncState;
  final int assignedShifts;
  final int completedShifts;
  final int presentCount;
  final double attendanceRate;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory MemberProfile.fromMap(Map<String, Object?> map) {
    final attRecords = (map['att_records'] as int?) ?? 0;
    final present = (map['present_cnt'] as int?) ?? 0;
    return MemberProfile(
      id: map['id'] as String,
      name: map['name'] as String,
      username: map['username'] as String,
      email: map['email'] as String,
      role: UserRole.fromValue(map['role'] as String),
      zoneId: map['zone_id'] as String?,
      zoneName: (map['zone_name'] as String?) ?? 'Unassigned',
      phone: map['phone'] as String?,
      isActive: (map['is_active'] as int? ?? 1) == 1,
      syncState: SyncState.fromValue(map['sync_state'] as String? ?? 'synced'),
      assignedShifts: (map['assigned_shifts'] as int?) ?? 0,
      completedShifts: (map['completed_shifts'] as int?) ?? 0,
      presentCount: present,
      attendanceRate: attRecords == 0 ? 0.0 : (present / attRecords) * 100.0,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }
}
