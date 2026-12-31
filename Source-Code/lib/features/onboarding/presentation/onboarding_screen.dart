import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/nightcore_shield_logo.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/presentation/auth_screen.dart';
import '../data/onboarding_repository.dart';

class _OnboardingPageData {
  const _OnboardingPageData({
    required this.badge,
    required this.title,
    required this.description,
    required this.icon,
    required this.accentColor,
    required this.highlights,
  });

  final String badge;
  final String title;
  final String description;
  final IconData icon;
  final Color accentColor;
  final List<String> highlights;
}

/// Three-page onboarding flow introducing Community Safety, Fair Scheduling,
/// and Patrol Management. Both **Get Started** and **Login** persist completion
/// in the shared SQLite `app_settings` table.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.onboardingRepository,
    required this.authRepository,
  });

  final OnboardingRepository onboardingRepository;
  final AuthRepository authRepository;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _saving = false;

  static const List<_OnboardingPageData> _pages = [
    _OnboardingPageData(
      badge: '01 • COMMUNITY SAFETY',
      title: 'Keep Every Block Protected',
      description:
          'Coordinate neighborhood watch teams day and night. Log incidents, track hazards, and send local alerts even with zero internet connection.',
      icon: Icons.security_rounded,
      accentColor: AppTheme.cyanSecondary,
      highlights: [
        'Works 100% offline with one shared SQLite database',
        'Instant local incident logging with severity badges',
        'No cloud dependency, no external APIs required',
      ],
    ),
    _OnboardingPageData(
      badge: '02 • FAIR SCHEDULING',
      title: 'Balanced Patrol Duty Rotations',
      description:
          'Create patrol shifts across zones and assign Admin, Community Leader, and Patrol Member duties transparently so no one is overloaded.',
      icon: Icons.calendar_month_rounded,
      accentColor: AppTheme.electricBlue,
      highlights: [
        'Clear zone coverage & time-slot assignments',
        'Role-based views for Leaders and Patrol Members',
        'Offline edits queue locally until synced back online',
      ],
    ),
    _OnboardingPageData(
      badge: '03 • PATROL MANAGEMENT',
      title: 'Attendance, Alerts & Analytics',
      description:
          'Verify shift check-ins, triage open incidents, broadcast updates, and review SQL-powered patrol readiness stats from one dashboard.',
      icon: Icons.insights_rounded,
      accentColor: AppTheme.cyanSecondary,
      highlights: [
        'Timestamped check-in & check-out attendance logs',
        'Local notification inbox & team broadcasts',
        'Salted password hashing — plaintext is never stored',
      ],
    ),
  ];

  Future<void> _completeAndNavigate(AuthScreenMode mode) async {
    if (_saving) return;
    setState(() => _saving = true);
    await widget.onboardingRepository.markCompleted();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => AuthScreen(
          authRepository: widget.authRepository,
          initialMode: mode,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isLastPage = _currentPage == _pages.length - 1;

    return Scaffold(
      backgroundColor: AppTheme.blackBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            children: [
              // Top bar with compact Nightcore emblem & Next/Skip control
              Row(
                children: [
                  const NightcoreShieldLogo(size: 36, glowIntensity: 0.45),
                  const SizedBox(width: 10),
                  Text(
                    'Community Patrol',
                    style: textTheme.titleMedium?.copyWith(
                      color: AppTheme.textWhite,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  if (!isLastPage)
                    TextButton(
                      onPressed: () => _pageController.animateToPage(
                        _pages.length - 1,
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeOutCubic,
                      ),
                      child: const Text(
                        'Skip',
                        style: TextStyle(color: AppTheme.cyanSecondary),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),

              // Swipeable onboarding pages
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _pages.length,
                  onPageChanged: (index) => setState(() => _currentPage = index),
                  itemBuilder: (context, index) => _OnboardingSlide(data: _pages[index]),
                ),
              ),

              const SizedBox(height: 16),

              // Animated dot indicators
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_pages.length, (index) {
                  final active = index == _currentPage;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    height: 8,
                    width: active ? 28 : 8,
                    decoration: BoxDecoration(
                      color: active ? AppTheme.cyanSecondary : AppTheme.cardBorder,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 24),

              // Primary CTA: Get Started
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _saving
                      ? null
                      : () => _completeAndNavigate(AuthScreenMode.register),
                  icon: const Icon(Icons.rocket_launch_outlined),
                  label: Text(_saving ? 'Saving...' : 'Get Started'),
                ),
              ),
              const SizedBox(height: 12),

              // Secondary CTA: Login
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.cyanSecondary,
                    side: const BorderSide(color: AppTheme.cyanSecondary, width: 1.2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  ),
                  onPressed: _saving
                      ? null
                      : () => _completeAndNavigate(AuthScreenMode.login),
                  icon: const Icon(Icons.login_rounded),
                  label: const Text('Login'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingSlide extends StatelessWidget {
  const _OnboardingSlide({required this.data});

  final _OnboardingPageData data;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      child: Column(
        children: [
          Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              color: AppTheme.cardBlueGrey,
              shape: BoxShape.circle,
              border: Border.all(
                color: data.accentColor.withValues(alpha: 0.65),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: data.accentColor.withValues(alpha: 0.18),
                  blurRadius: 28,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Icon(data.icon, size: 52, color: data.accentColor),
          ),
          const SizedBox(height: 24),
          Text(
            data.badge,
            style: textTheme.labelMedium?.copyWith(
              color: data.accentColor,
              letterSpacing: 1.6,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            data.title,
            textAlign: TextAlign.center,
            style: textTheme.headlineSmall?.copyWith(
              color: AppTheme.textWhite,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            data.description,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: AppTheme.textLightGrey,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 22),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: data.highlights
                    .map(
                      (point) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.check_circle_outline_rounded,
                              size: 18,
                              color: data.accentColor,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                point,
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppTheme.textWhite,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
