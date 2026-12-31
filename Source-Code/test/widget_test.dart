import 'package:community_patrol/app.dart';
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

void main() {
  testWidgets('Splash screen shows Nightcore Shield and routes to Onboarding', (tester) async {
    final repo = _InMemoryOnboardingRepository();

    await tester.pumpWidget(
      CommunityPatrolApp(
        onboardingRepository: repo,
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
