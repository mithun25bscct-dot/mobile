import 'package:material_ui/material_ui.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/onboarding/data/onboarding_repository.dart';
import 'features/onboarding/presentation/splash_screen.dart';

class CommunityPatrolApp extends StatelessWidget {
  const CommunityPatrolApp({
    super.key,
    this.onboardingRepository,
    this.authRepository,
    this.splashDuration = const Duration(milliseconds: 1900),
  });

  final OnboardingRepository? onboardingRepository;
  final AuthRepository? authRepository;
  final Duration splashDuration;

  @override
  Widget build(BuildContext context) {
    final onboardingRepo = onboardingRepository ?? OnboardingRepository();
    final authRepo = authRepository ?? AuthRepository();
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      home: SplashScreen(
        onboardingRepository: onboardingRepo,
        authRepository: authRepo,
        splashDuration: splashDuration,
      ),
    );
  }
}
