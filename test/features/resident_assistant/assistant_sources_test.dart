import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:building_management_app/features/resident_assistant/widgets/assistant_sources.dart';

void main() {
  testWidgets('renders nothing when there are no sources', (tester) async {
    await tester.pumpWidget(
      const CupertinoApp(
        home: CupertinoPageScaffold(child: AssistantSourcesFooter()),
      ),
    );

    expect(find.text('Sources'), findsNothing);
  });

  testWidgets('keeps source details behind the Sources control', (
    tester,
  ) async {
    await tester.pumpWidget(
      const CupertinoApp(
        home: CupertinoPageScaffold(
          child: AssistantSourcesFooter(
            sources: [
              {
                'title': 'Pool rules',
                'category': 'community',
                'category_name': 'Building rules',
                'date': '2026-07-22',
                'id': 'internal-id',
              },
            ],
          ),
        ),
      ),
    );

    expect(find.text('📎'), findsOneWidget);
    expect(find.text('Sources'), findsOneWidget);
    expect(find.text('Pool rules'), findsNothing);
    expect(find.text('community'), findsNothing);
    expect(find.text('internal-id'), findsNothing);

    await tester.tap(find.text('Sources'));
    await tester.pumpAndSettle();

    expect(find.text('Pool rules'), findsOneWidget);
    expect(find.textContaining('Building rules'), findsOneWidget);
    expect(find.text('community'), findsNothing);
    expect(find.text('internal-id'), findsNothing);
  });

  testWidgets('hides generic or explicitly unused source metadata', (
    tester,
  ) async {
    await tester.pumpWidget(
      const CupertinoApp(
        home: CupertinoPageScaffold(
          child: AssistantSourcesFooter(
            sources: [
              {'type': 'community', 'count': 1},
              {'title': 'Unused announcement', 'used': false},
            ],
          ),
        ),
      ),
    );

    expect(find.text('Sources'), findsNothing);
  });
}
