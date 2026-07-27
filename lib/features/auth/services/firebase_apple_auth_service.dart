import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';

enum FirebaseAppleAuthFailureType {
  cancelled,
  invalidCredential,
  disabledUser,
  tokenRetrievalFailed,
  networkFailure,
  signInFailed,
  unknown,
}

sealed class FirebaseAppleAuthOutcome {
  const FirebaseAppleAuthOutcome();
}

final class FirebaseAppleAuthSuccess extends FirebaseAppleAuthOutcome {
  const FirebaseAppleAuthSuccess({
    required this.idToken,
    this.email,
    this.displayName,
    this.photoUrl,
  });

  final String idToken;
  final String? email;
  final String? displayName;
  final String? photoUrl;
}

final class FirebaseAppleAuthCancelled extends FirebaseAppleAuthOutcome {
  const FirebaseAppleAuthCancelled();
}

final class FirebaseAppleAuthFailure extends FirebaseAppleAuthOutcome {
  const FirebaseAppleAuthFailure({required this.type, required this.message});

  final FirebaseAppleAuthFailureType type;
  final String message;
}

final class FirebaseAppleIdentity {
  const FirebaseAppleIdentity({
    required this.idToken,
    this.email,
    this.displayName,
    this.photoUrl,
  });

  final String idToken;
  final String? email;
  final String? displayName;
  final String? photoUrl;
}

abstract interface class AppleSignInGateway {
  Future<FirebaseAppleIdentity?> signIn();
}

class FirebaseAppleSignInGateway implements AppleSignInGateway {
  FirebaseAppleSignInGateway({FirebaseAuth? firebaseAuth})
    : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  final FirebaseAuth _firebaseAuth;

  @override
  Future<FirebaseAppleIdentity?> signIn() async {
    final provider = AppleAuthProvider()
      ..addScope('email')
      ..addScope('name');
    final credential = await _firebaseAuth.signInWithProvider(provider);
    final user = credential.user;

    if (user == null) {
      throw PlatformException(
        code: 'firebase_auth_missing_user',
        message: 'Firebase Auth did not return a signed-in user.',
      );
    }

    final idToken = await user.getIdToken(true);
    if (idToken == null || idToken.isEmpty) {
      throw PlatformException(
        code: 'firebase_auth_missing_id_token',
        message: 'Firebase Auth did not return an ID token.',
      );
    }

    return FirebaseAppleIdentity(
      idToken: idToken,
      email: user.email,
      displayName: user.displayName,
      photoUrl: user.photoURL,
    );
  }
}

class FirebaseAppleAuthService {
  FirebaseAppleAuthService({required AppleSignInGateway appleSignInGateway})
    : _appleSignInGateway = appleSignInGateway;

  final AppleSignInGateway _appleSignInGateway;

  Future<FirebaseAppleAuthOutcome> signIn() async {
    try {
      final identity = await _appleSignInGateway.signIn();
      if (identity == null) {
        return const FirebaseAppleAuthCancelled();
      }

      if (identity.idToken.isEmpty) {
        return const FirebaseAppleAuthFailure(
          type: FirebaseAppleAuthFailureType.tokenRetrievalFailed,
          message: 'Apple Sign-In did not return a usable Firebase token.',
        );
      }

      return FirebaseAppleAuthSuccess(
        idToken: identity.idToken,
        email: identity.email,
        displayName: identity.displayName,
        photoUrl: identity.photoUrl,
      );
    } on FirebaseAuthException catch (exception) {
      return _mapFirebaseAuthException(exception);
    } on FirebaseException catch (exception) {
      return _mapFirebaseException(exception);
    } on PlatformException catch (exception) {
      return _mapPlatformException(exception);
    } catch (_) {
      return const FirebaseAppleAuthFailure(
        type: FirebaseAppleAuthFailureType.unknown,
        message: 'Unable to sign in with Apple right now. Please try again.',
      );
    }
  }

  FirebaseAppleAuthOutcome _mapFirebaseAuthException(
    FirebaseAuthException exception,
  ) {
    final code = exception.code.toLowerCase();
    if (_isCancellation(code)) {
      return const FirebaseAppleAuthCancelled();
    }

    if (code == 'user-disabled') {
      return const FirebaseAppleAuthFailure(
        type: FirebaseAppleAuthFailureType.disabledUser,
        message: 'This Apple account is disabled.',
      );
    }

    if (code == 'invalid-credential' ||
        code == 'credential-already-in-use' ||
        code == 'account-exists-with-different-credential' ||
        code == 'operation-not-allowed') {
      return const FirebaseAppleAuthFailure(
        type: FirebaseAppleAuthFailureType.invalidCredential,
        message: 'Unable to verify the Apple credential. Please try again.',
      );
    }

    if (code == 'network-request-failed') {
      return const FirebaseAppleAuthFailure(
        type: FirebaseAppleAuthFailureType.networkFailure,
        message: 'Network error while signing in with Apple.',
      );
    }

    return FirebaseAppleAuthFailure(
      type: FirebaseAppleAuthFailureType.unknown,
      message:
          exception.message ??
          'Unable to sign in with Apple right now. Please try again.',
    );
  }

  FirebaseAppleAuthOutcome _mapFirebaseException(FirebaseException exception) {
    if (exception.code.toLowerCase() == 'network-request-failed') {
      return const FirebaseAppleAuthFailure(
        type: FirebaseAppleAuthFailureType.networkFailure,
        message: 'Network error while signing in with Apple.',
      );
    }

    return FirebaseAppleAuthFailure(
      type: FirebaseAppleAuthFailureType.unknown,
      message:
          exception.message ??
          'Unable to sign in with Apple right now. Please try again.',
    );
  }

  FirebaseAppleAuthOutcome _mapPlatformException(PlatformException exception) {
    final code = exception.code.toLowerCase();
    if (_isCancellation(code)) {
      return const FirebaseAppleAuthCancelled();
    }

    if (code.contains('network')) {
      return const FirebaseAppleAuthFailure(
        type: FirebaseAppleAuthFailureType.networkFailure,
        message: 'Network error while signing in with Apple.',
      );
    }

    return FirebaseAppleAuthFailure(
      type: FirebaseAppleAuthFailureType.unknown,
      message:
          exception.message ??
          'Unable to sign in with Apple right now. Please try again.',
    );
  }

  bool _isCancellation(String code) {
    return code.contains('cancel') || code == 'web-context-cancelled';
  }
}
