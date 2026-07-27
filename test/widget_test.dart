import 'package:building_management_app/core/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  testWidgets('App boots to splash', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: BuildingManagementApp()),
    );
    expect(find.text('Connecting your home...'), findsOneWidget);
  });
}
