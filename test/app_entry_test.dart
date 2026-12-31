import 'package:flutter_test/flutter_test.dart';

import 'package:english_master_ai/main.dart';

void main() {
  testWidgets('app opens directly in Speaking Studio', (tester) async {
    await tester.pumpWidget(const EnglishMasterAI());

    expect(find.byType(SpeakingHome), findsOneWidget);
    expect(find.text('English Master AI'), findsOneWidget);
    expect(find.text('Introduce yourself'), findsOneWidget);
  });
}
