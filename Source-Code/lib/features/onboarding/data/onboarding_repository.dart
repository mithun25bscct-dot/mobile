import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';

/// Persists onboarding completion state inside the shared SQLite `app_settings` table.
class OnboardingRepository {
  OnboardingRepository({AppDatabase? database})
      : _db = database ?? AppDatabase.instance;

  final AppDatabase _db;

  Future<bool> isCompleted() async {
    final raw = await _db.getSetting(AppConstants.settingOnboardingCompleted);
    return raw == 'true';
  }

  Future<void> markCompleted() async {
    await _db.setSetting(AppConstants.settingOnboardingCompleted, 'true');
  }

  Future<void> reset() async {
    await _db.setSetting(AppConstants.settingOnboardingCompleted, 'false');
  }
}
