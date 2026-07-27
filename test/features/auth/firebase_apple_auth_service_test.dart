import 'package:building_management_app/features/auth/services/firebase_apple_auth_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FirebaseAppleAuthService', () {
    test('returns a Firebase ID token on success', () async {
      final service = FirebaseAppleAuthService(
        appleSignInGateway: _FakeAppleSignInGateway(
          const FirebaseAppleIdentity(
            idToken: 'firebase-apple-id-token',
            email: 'resident@example.com',
            displayName: 'Resident',
          ),
        ),
      );

      final outcome = await service.signIn();

      expect(outcome, isA<FirebaseAppleAuthSuccess>());
      expect(
        (outcome as FirebaseAppleAuthSuccess).idToken,
        'firebase-apple-id-token',
      );
    });

    test('maps user cancellation without returning an error', () async {
      final service = FirebaseAppleAuthService(
        appleSignInGateway: _FakeAppleSignInGateway(null),
      );

      expect(await service.signIn(), isA<FirebaseAppleAuthCancelled>());
    });

    test('maps Firebase network failures safely', () async {
      final service = FirebaseAppleAuthService(
        appleSignInGateway: _ThrowingAppleSignInGateway(
          FirebaseAuthException(code: 'network-request-failed'),
        ),
      );

      final outcome = await service.signIn();

      expect(outcome, isA<FirebaseAppleAuthFailure>());
      expect(
        (outcome as FirebaseAppleAuthFailure).type,
        FirebaseAppleAuthFailureType.networkFailure,
      );
    });
  });
}

class _FakeAppleSignInGateway implements AppleSignInGateway {
  _FakeAppleSignInGateway(this.identity);

  final FirebaseAppleIdentity? identity;

  @override
  Future<FirebaseAppleIdentity?> signIn() async => identity;
}

class _ThrowingAppleSignInGateway implements AppleSignInGateway {
  _ThrowingAppleSignInGateway(this.error);

  final Object error;

  @override
  Future<FirebaseAppleIdentity?> signIn() async => throw error;
}
