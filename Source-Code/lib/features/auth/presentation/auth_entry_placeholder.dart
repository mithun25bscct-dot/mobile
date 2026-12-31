import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/nightcore_shield_logo.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../onboarding/data/onboarding_repository.dart';
import '../../onboarding/presentation/onboarding_screen.dart';

enum AuthEntryMode { login, register }

/// Clean landing screen shown after onboarding completion.
///
/// Full local SQLite role-based Login/Registration (Admin, Community Leader,
/// Patrol Member) will replace this placeholder in Milestone M1.
class AuthEntryPlaceholder extends StatelessWidget {
  const AuthEntryPlaceholder({
    super.key,
    required this.initialTab,
    required this.onboardingRepository,
  });

  final AuthEntryMode initialTab;
  final OnboardingRepository onboardingRepository;

  @override
  Widget build(BuildContext context) {
    final isLogin = initialTab == AuthEntryMode.login;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppTheme.blackBackground,
      appBar: AppBar(
        title: Text(isLogin ? 'Login' : 'Get Started'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const NightcoreShieldLogo(size: 84, glowIntensity: 0.65),
                  const SizedBox(height: 16),
                  Text(
                    isLogin ? 'Welcome Back' : 'Create Your Account',
                    style: textTheme.headlineSmall?.copyWith(
                      color: AppTheme.textWhite,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Onboarding completion is saved in SQLite (app_settings). Full role-based Auth with salted password hashing arrives in Milestone M1.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textLightGrey,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      StatusChip(
                        label: 'Onboarding Saved (SQLite)',
                        color: AppTheme.onlineColor,
                        icon: Icons.verified_outlined,
                      ),
                      StatusChip(
                        label: 'Next: M1 Auth',
                        color: AppTheme.cyanSecondary,
                        icon: Icons.lock_outline,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  TextButton.icon(
                    onPressed: () async {
                      await onboardingRepository.reset();
                      if (!context.mounted) return;
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute<void>(
                          builder: (_) => OnboardingScreen(
                            onboardingRepository: onboardingRepository,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.replay_rounded, color: AppTheme.cyanSecondary),
                    label: const Text(
                      'Replay Onboarding',
                      style: TextStyle(color: AppTheme.cyanSecondary),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
