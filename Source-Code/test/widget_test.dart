import 'package:community_patrol/app.dart';
import 'package:community_patrol/features/auth/data/auth_repository.dart';
import 'package:community_patrol/features/auth/domain/app_user.dart';
import 'package:community_patrol/features/onboarding/data/onboarding_repository.dart';
import 'package:flutter_test/flutter_test.dart';

class _InMemoryOnboardingRepository extends OnboardingRepository {
  bool _completed = false;

  @override
  Future<bool> isCompleted() async => _completed;

  @override
  Future<void> markCompleted() async => _completed = true;

  @override
  Future<void> reset() async => _completed = false;
}

class _StubAuthRepository extends AuthRepository {
  @override
  Future<void> seedDefaultsIfNeeded() async {}

  @override
  Future<bool> isOnline() async => true;

  @override
  Future<int> getPendingSyncCount() async => 0;

  @override
  Future<AppUser?> getCurrentUser() async => null;
}

void main() {
  testWidgets('Splash screen shows Nightcore Shield and routes to Onboarding', (tester) async {
    await tester.pumpWidget(
      CommunityPatrolApp(
        onboardingRepository: _InMemoryOnboardingRepository(),
        authRepository: _StubAuthRepository(),
        splashDuration: const Duration(milliseconds: 200),
      ),
    );

    expect(find.text('Offline Community Patrol'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('Keep Every Block Protected'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
  });
}
