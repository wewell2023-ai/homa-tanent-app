import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

enum FirebaseGoogleAuthFailureType {
  cancelled,
  invalidCredential,
  disabledUser,
  tokenRetrievalFailed,
  networkFailure,
  signInFailed,
  unknown,
}

sealed class FirebaseGoogleAuthOutcome {
  const FirebaseGoogleAuthOutcome();
}

final class FirebaseGoogleAuthSuccess extends FirebaseGoogleAuthOutcome {
  const FirebaseGoogleAuthSuccess({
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

final class FirebaseGoogleAuthCancelled extends FirebaseGoogleAuthOutcome {
  const FirebaseGoogleAuthCancelled();
}

final class FirebaseGoogleAuthFailure extends FirebaseGoogleAuthOutcome {
  const FirebaseGoogleAuthFailure({required this.type, required this.message});

  final FirebaseGoogleAuthFailureType type;
  final String message;
}

final class GoogleSignInIdentity {
  const GoogleSignInIdentity({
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

final class FirebaseSignedInIdentity {
  const FirebaseSignedInIdentity({
    required this.idToken,
    this.email,
    this.displayName,
    this.photoUrl,
    this.emailVerified = false,
  });

  final String idToken;
  final String? email;
  final String? displayName;
  final String? photoUrl;
  final bool emailVerified;
}

abstract interface class GoogleSignInGateway {
  Future<GoogleSignInIdentity?> signIn();

  Future<void> signOut();
}

abstract interface class FirebaseAuthGateway {
  Future<FirebaseSignedInIdentity> signInWithGoogle({required String idToken});

  Future<void> signOut();
}

class GoogleSignInGatewayAdapter implements GoogleSignInGateway {
  GoogleSignInGatewayAdapter({GoogleSignIn? googleSignIn})
    : _googleSignIn = googleSignIn ?? GoogleSignIn.instance;

  final GoogleSignIn _googleSignIn;
  Future<void>? _initializeFuture;

  Future<void> _ensureInitialized() {
    _initializeFuture ??= _googleSignIn.initialize();
    return _initializeFuture!;
  }

  @override
  Future<GoogleSignInIdentity?> signIn() async {
    await _ensureInitialized();

    try {
      final account = await _googleSignIn.authenticate(
        scopeHint: const ['email'],
      );
      final idToken = account.authentication.idToken;

      if (idToken == null || idToken.isEmpty) {
        throw PlatformException(
          code: 'google_sign_in_missing_id_token',
          message: 'Google Sign-In did not return an ID token.',
        );
      }

      return GoogleSignInIdentity(
        idToken: idToken,
        email: account.email,
        displayName: account.displayName,
        photoUrl: account.photoUrl,
      );
    } on GoogleSignInException catch (exception) {
      final code = exception.code;
      if (code == GoogleSignInExceptionCode.canceled ||
          code == GoogleSignInExceptionCode.interrupted ||
          code == GoogleSignInExceptionCode.uiUnavailable) {
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<void> signOut() async {
    await _googleSignIn.signOut();
  }
}

class FirebaseAuthGatewayAdapter implements FirebaseAuthGateway {
  FirebaseAuthGatewayAdapter({FirebaseAuth? firebaseAuth})
    : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  final FirebaseAuth _firebaseAuth;

  @override
  Future<FirebaseSignedInIdentity> signInWithGoogle({
    required String idToken,
  }) async {
    final credential = GoogleAuthProvider.credential(idToken: idToken);
    final userCredential = await _firebaseAuth.signInWithCredential(credential);
    final user = userCredential.user;

    if (user == null) {
      throw PlatformException(
        code: 'firebase_auth_missing_user',
        message: 'Firebase Auth did not return a signed-in user.',
      );
    }

    final freshIdToken = await user.getIdToken(true);
    if (freshIdToken == null || freshIdToken.isEmpty) {
      throw PlatformException(
        code: 'firebase_auth_missing_id_token',
        message: 'Firebase Auth did not return an ID token.',
      );
    }

    return FirebaseSignedInIdentity(
      idToken: freshIdToken,
      email: user.email,
      displayName: user.displayName,
      photoUrl: user.photoURL,
      emailVerified: user.emailVerified,
    );
  }

  @override
  Future<void> signOut() async {
    await _firebaseAuth.signOut();
  }
}

class FirebaseGoogleAuthService {
  FirebaseGoogleAuthService({
    required GoogleSignInGateway googleSignInGateway,
    required FirebaseAuthGateway firebaseAuthGateway,
  }) : _googleSignInGateway = googleSignInGateway,
       _firebaseAuthGateway = firebaseAuthGateway;

  final GoogleSignInGateway _googleSignInGateway;
  final FirebaseAuthGateway _firebaseAuthGateway;

  Future<FirebaseGoogleAuthOutcome> signIn() async {
    try {
      final googleIdentity = await _googleSignInGateway.signIn();
      if (googleIdentity == null) {
        return const FirebaseGoogleAuthCancelled();
      }

      if (googleIdentity.idToken.isEmpty) {
        return const FirebaseGoogleAuthFailure(
          type: FirebaseGoogleAuthFailureType.tokenRetrievalFailed,
          message: 'Google Sign-In did not return a usable Firebase token.',
        );
      }

      final firebaseIdentity = await _firebaseAuthGateway.signInWithGoogle(
        idToken: googleIdentity.idToken,
      );

      return FirebaseGoogleAuthSuccess(
        idToken: firebaseIdentity.idToken,
        email: firebaseIdentity.email,
        displayName: firebaseIdentity.displayName,
        photoUrl: firebaseIdentity.photoUrl,
      );
    } on FirebaseAuthException catch (exception) {
      return _mapFirebaseAuthException(exception);
    } on FirebaseException catch (exception) {
      return _mapFirebaseException(exception);
    } on PlatformException catch (exception) {
      return _mapPlatformException(exception);
    } catch (_) {
      return const FirebaseGoogleAuthFailure(
        type: FirebaseGoogleAuthFailureType.unknown,
        message: 'Unable to sign in with Google right now. Please try again.',
      );
    }
  }

  Future<void> signOut() async {
    try {
      await _googleSignInGateway.signOut();
    } catch (_) {}

    try {
      await _firebaseAuthGateway.signOut();
    } catch (_) {}
  }

  FirebaseGoogleAuthOutcome _mapFirebaseAuthException(
    FirebaseAuthException exception,
  ) {
    final code = exception.code.toLowerCase();
    if (code == 'user-disabled') {
      return const FirebaseGoogleAuthFailure(
        type: FirebaseGoogleAuthFailureType.disabledUser,
        message: 'This Google account is disabled.',
      );
    }

    if (code == 'invalid-credential' ||
        code == 'credential-already-in-use' ||
        code == 'account-exists-with-different-credential' ||
        code == 'operation-not-allowed') {
      return const FirebaseGoogleAuthFailure(
        type: FirebaseGoogleAuthFailureType.invalidCredential,
        message: 'Unable to verify the Google credential. Please try again.',
      );
    }

    if (code == 'network-request-failed') {
      return const FirebaseGoogleAuthFailure(
        type: FirebaseGoogleAuthFailureType.networkFailure,
        message: 'Network error while signing in with Google.',
      );
    }

    return FirebaseGoogleAuthFailure(
      type: FirebaseGoogleAuthFailureType.unknown,
      message:
          exception.message ??
          'Unable to sign in with Google right now. Please try again.',
    );
  }

  FirebaseGoogleAuthOutcome _mapFirebaseException(FirebaseException exception) {
    final code = exception.code.toLowerCase();
    if (code == 'user-disabled') {
      return const FirebaseGoogleAuthFailure(
        type: FirebaseGoogleAuthFailureType.disabledUser,
        message: 'This Google account is disabled.',
      );
    }

    if (code == 'network-request-failed') {
      return const FirebaseGoogleAuthFailure(
        type: FirebaseGoogleAuthFailureType.networkFailure,
        message: 'Network error while signing in with Google.',
      );
    }

    return FirebaseGoogleAuthFailure(
      type: FirebaseGoogleAuthFailureType.unknown,
      message:
          exception.message ??
          'Unable to sign in with Google right now. Please try again.',
    );
  }

  FirebaseGoogleAuthOutcome _mapPlatformException(PlatformException exception) {
    final code = exception.code.toLowerCase();
    if (code.contains('cancel')) {
      return const FirebaseGoogleAuthCancelled();
    }

    if (code.contains('network')) {
      return const FirebaseGoogleAuthFailure(
        type: FirebaseGoogleAuthFailureType.networkFailure,
        message: 'Network error while signing in with Google.',
      );
    }

    if (code.contains('credential')) {
      return const FirebaseGoogleAuthFailure(
        type: FirebaseGoogleAuthFailureType.invalidCredential,
        message: 'Unable to verify the Google credential. Please try again.',
      );
    }

    return FirebaseGoogleAuthFailure(
      type: FirebaseGoogleAuthFailureType.unknown,
      message:
          exception.message ??
          'Unable to sign in with Google right now. Please try again.',
    );
  }
}
