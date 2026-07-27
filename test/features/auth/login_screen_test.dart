import 'package:building_management_app/features/auth/models/apple_sign_in_result.dart';
import 'package:building_management_app/features/auth/models/auth_session.dart';
import 'package:building_management_app/features/auth/models/google_sign_in_result.dart';
import 'package:building_management_app/features/auth/providers/auth_provider.dart';
import 'package:building_management_app/features/auth/screens/login_screen.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Sign In screen supports Google and Apple', (tester) async {
    final notifier = _FakeLoginAuthNotifier();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [authProvider.overrideWith(() => notifier)],
        child: const CupertinoApp(home: LoginScreen()),
      ),
    );

    expect(find.text('Welcome home'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Continue with Apple'), findsOneWidget);

    await tester.tap(find.text('Continue with Google'));
    await tester.pump();
    expect(notifier.googleSignInCalls, 1);

    await tester.tap(find.text('Continue with Apple'));
    await tester.pump();
    expect(notifier.appleSignInCalls, 1);
  });
}

class _FakeLoginAuthNotifier extends AuthNotifier {
  int googleSignInCalls = 0;
  int appleSignInCalls = 0;

  @override
  AuthSession build() => const AuthSession(status: AuthStatus.unauthenticated);

  @override
  Future<GoogleSignInResult> signInWithGoogle() async {
    googleSignInCalls += 1;
    return const GoogleSignInCancelled();
  }

  @override
  Future<AppleSignInResult> signInWithApple() async {
    appleSignInCalls += 1;
    return const AppleSignInCancelled();
  }
}
