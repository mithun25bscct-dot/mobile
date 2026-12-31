import 'package:material_ui/material_ui.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'features/onboarding/data/onboarding_repository.dart';
import 'features/onboarding/presentation/splash_screen.dart';

class CommunityPatrolApp extends StatelessWidget {
  const CommunityPatrolApp({
    super.key,
    this.onboardingRepository,
    this.splashDuration = const Duration(milliseconds: 1900),
  });

  final OnboardingRepository? onboardingRepository;
  final Duration splashDuration;

  @override
  Widget build(BuildContext context) {
    final repo = onboardingRepository ?? OnboardingRepository();
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      home: SplashScreen(
        onboardingRepository: repo,
        splashDuration: splashDuration,
      ),
    );
  }
}
