/// App-wide constants for Offline Community Patrol.
abstract final class AppConstants {
  static const String appName = 'Offline Community Patrol';
  static const String databaseName = 'community_patrol.db';
  static const int databaseVersion = 1;

  // Settings keys stored in SQLite `app_settings` table
  static const String settingThemeMode = 'theme_mode';
  static const String settingIsOnline = 'is_online';
  static const String settingSessionUserId = 'session_user_id';
  static const String settingOnboardingCompleted = 'onboarding_completed';
  static const String settingSeededV1 = 'seeded_v1';
}

enum UserRole {
  admin('admin', 'Admin'),
  leader('leader', 'Community Leader'),
  member('member', 'Patrol Member');

  const UserRole(this.value, this.label);
  final String value;
  final String label;

  static UserRole fromValue(String value) =>
      UserRole.values.firstWhere((r) => r.value == value, orElse: () => UserRole.member);
}

enum SyncState {
  pending('pending', 'Pending Sync'),
  synced('synced', 'Synced');

  const SyncState(this.value, this.label);
  final String value;
  final String label;

  static SyncState fromValue(String value) =>
      SyncState.values.firstWhere((s) => s.value == value, orElse: () => SyncState.pending);
}
