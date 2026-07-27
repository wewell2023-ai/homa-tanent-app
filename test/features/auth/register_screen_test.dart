import 'package:building_management_app/features/auth/models/auth_session.dart';
import 'package:building_management_app/features/auth/providers/auth_provider.dart';
import 'package:building_management_app/features/auth/screens/register_screen.dart';
import 'package:building_management_app/models/api_error.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Create Account screen supports Google and Apple', (
    tester,
  ) async {
    final notifier = _FakeRegisterAuthNotifier();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [authProvider.overrideWith(() => notifier)],
        child: const CupertinoApp(home: RegisterScreen()),
      ),
    );

    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Continue with Apple'), findsOneWidget);
    expect(find.text('or continue with email'), findsOneWidget);

    await tester.tap(find.text('Continue with Google'));
    await tester.pump();

    expect(notifier.googleRegistrationCalls, 1);

    await tester.tap(find.text('Continue with Apple'));
    await tester.pump();

    expect(notifier.appleRegistrationCalls, 1);
  });
}

class _FakeRegisterAuthNotifier extends AuthNotifier {
  int googleRegistrationCalls = 0;
  int appleRegistrationCalls = 0;

  @override
  AuthSession build() => const AuthSession(status: AuthStatus.unauthenticated);

  @override
  Future<ApiError?> registerWithGoogle() async {
    googleRegistrationCalls += 1;
    return null;
  }

  @override
  Future<ApiError?> registerWithApple() async {
    appleRegistrationCalls += 1;
    return null;
  }
}
