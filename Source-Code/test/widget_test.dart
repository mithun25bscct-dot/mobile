import 'package:flutter_test/flutter_test.dart';
import 'package:community_patrol/app.dart';

void main() {
  testWidgets('App skeleton renders Clean Architecture status', (tester) async {
    await tester.pumpWidget(const CommunityPatrolApp());

    expect(find.text('Offline Community Patrol'), findsOneWidget);
    expect(find.text('Clean Architecture Ready'), findsOneWidget);
  });
}
