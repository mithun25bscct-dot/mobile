import '../../../core/constants/app_constants.dart';

/// Domain entity representing an authenticated patrol user.
///
/// Intentionally omits `passwordHash` so secrets never leak into UI state.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.username,
    required this.email,
    required this.role,
    this.zoneId,
    this.phone,
    this.isActive = true,
    this.syncState = SyncState.synced,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String username;
  final String email;
  final UserRole role;
  final String? zoneId;
  final String? phone;
  final bool isActive;
  final SyncState syncState;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory AppUser.fromMap(Map<String, Object?> map) {
    return AppUser(
      id: map['id'] as String,
      name: map['name'] as String,
      username: map['username'] as String,
      email: map['email'] as String,
      role: UserRole.fromValue(map['role'] as String),
      zoneId: map['zone_id'] as String?,
      phone: map['phone'] as String?,
      isActive: (map['is_active'] as int? ?? 1) == 1,
      syncState: SyncState.fromValue(map['sync_state'] as String? ?? 'synced'),
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }
}
