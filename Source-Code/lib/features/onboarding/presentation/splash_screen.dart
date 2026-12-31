import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/nightcore_shield_logo.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/presentation/auth_home_screen.dart';
import '../../auth/presentation/auth_screen.dart';
import '../../dashboard/presentation/admin_dashboard_screen.dart';
import '../data/onboarding_repository.dart';
import 'onboarding_screen.dart';

/// Animated splash screen displaying the custom Nightcore Shield logo.
///
/// Checks SQLite `app_settings` (`onboarding_completed`) and active session
/// while animating, then routes to Onboarding, AuthScreen, or AuthHomeScreen.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.onboardingRepository,
    required this.authRepository,
    this.splashDuration = const Duration(milliseconds: 1900),
  });

  final OnboardingRepository onboardingRepository;
  final AuthRepository authRepository;
  final Duration splashDuration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _glowAnimation;
  Timer? _navigationTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _scaleAnimation = Tween<double>(begin: 0.72, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.65, curve: Curves.easeOut),
      ),
    );
    _glowAnimation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    _controller.forward();
    _scheduleNavigation();
  }

  void _scheduleNavigation() {
    _navigationTimer = Timer(widget.splashDuration, () async {
      final completed = await widget.onboardingRepository.isCompleted();
      final currentUser =
          completed ? await widget.authRepository.getCurrentUser() : null;
      if (!mounted) return;
      final Widget target;
      if (!completed) {
        target = OnboardingScreen(
          onboardingRepository: widget.onboardingRepository,
          authRepository: widget.authRepository,
        );
      } else if (currentUser != null) {
        target = currentUser.role == UserRole.admin
            ? AdminDashboardScreen(
                user: currentUser,
                authRepository: widget.authRepository,
              )
            : AuthHomeScreen(
                user: currentUser,
                authRepository: widget.authRepository,
              );
      } else {
        target = AuthScreen(authRepository: widget.authRepository);
      }

      Navigator.of(context).pushReplacement(
        PageRouteBuilder<void>(
          transitionDuration: const Duration(milliseconds: 450),
          pageBuilder: (_, _, _) => target,
          transitionsBuilder: (_, animation, _, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      );
    });
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppTheme.blackBackground,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.15),
            radius: 0.95,
            colors: [
              AppTheme.navyPrimary,
              AppTheme.blackBackground,
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return Opacity(
                  opacity: _fadeAnimation.value,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Transform.scale(
                        scale: _scaleAnimation.value,
                        child: NightcoreShieldLogo(
                          size: 148,
                          glowIntensity: _glowAnimation.value,
                        ),
                      ),
                      const SizedBox(height: 28),
                      Text(
                        AppConstants.appName,
                        textAlign: TextAlign.center,
                        style: textTheme.headlineSmall?.copyWith(
                          color: AppTheme.textWhite,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'NIGHTCORE WATCH • OFFLINE-FIRST SQLITE',
                        style: textTheme.labelSmall?.copyWith(
                          color: AppTheme.cyanSecondary,
                          letterSpacing: 1.8,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 36),
                      SizedBox(
                        width: 140,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: _controller.value,
                            minHeight: 3,
                            backgroundColor: AppTheme.cardBlueGrey,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppTheme.electricBlue,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
