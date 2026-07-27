import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:building_management_app/core/roles/app_role.dart';
import 'package:building_management_app/core/roles/app_role_provider.dart';
import 'package:building_management_app/core/roles/app_role_storage.dart';
import 'package:building_management_app/core/selected_unit_provider.dart';
import 'package:building_management_app/features/auth/models/auth_session.dart';
import 'package:building_management_app/features/auth/models/apple_sign_in_result.dart';
import 'package:building_management_app/features/auth/models/google_sign_in_result.dart';
import 'package:building_management_app/features/auth/providers/auth_provider.dart';
import 'package:building_management_app/features/auth/services/auth_service.dart';
import 'package:building_management_app/features/auth/services/firebase_apple_auth_service.dart';
import 'package:building_management_app/features/auth/services/firebase_google_auth_service.dart';
import 'package:building_management_app/features/onboarding/models/resident_session.dart';
import 'package:building_management_app/features/units/providers/pending_invitation_provider.dart';
import 'package:building_management_app/services/api/dio_provider.dart';
import 'package:building_management_app/services/token_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Firebase Google sign-in flow', () {
    test(
      'AuthService exchanges Firebase token and persists Sanctum token',
      () async {
        final tokenStorage = _RecordingTokenStorage();
        final dio = Dio();

        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) async {
              final token = await tokenStorage.readToken();
              if (token != null && token.isNotEmpty) {
                options.headers['Authorization'] = 'Bearer $token';
              }

              if (options.path == '/auth/firebase/exchange') {
                handler.resolve(
                  Response<Map<String, dynamic>>(
                    requestOptions: options,
                    statusCode: 200,
                    data: {
                      'token': 'sanctum-token-123',
                      'token_type': 'Bearer',
                      'user': {
                        'id': 'user-1',
                        'name': 'Homai Admin',
                        'email': 'info@homai.ca',
                      },
                    },
                  ),
                );
                return;
              }

              if (options.path == '/auth/me') {
                expect(
                  options.headers['Authorization'],
                  'Bearer sanctum-token-123',
                );
                handler.resolve(
                  Response<Map<String, dynamic>>(
                    requestOptions: options,
                    statusCode: 200,
                    data: {
                      'data': {
                        'user': {
                          'id': 'user-1',
                          'name': 'Homai Admin',
                          'email': 'info@homai.ca',
                        },
                        'onboarding_state': 'verified_resident',
                        'resident_buildings': const [],
                        'occupancies': const [],
                      },
                    },
                  ),
                );
                return;
              }

              handler.next(options);
            },
          ),
        );

        final service = AuthService(dio: dio, tokenStorage: tokenStorage);
        final session = await service.signInWithFirebase(
          idToken: 'firebase-id-token',
        );

        expect(tokenStorage.writes, ['sanctum-token-123']);
        expect(session.user.email, 'info@homai.ca');
        expect(session.isVerified, isTrue);
      },
    );

    test(
      'AuthService registers Firebase token, invitation token, and persists Sanctum token',
      () async {
        final tokenStorage = _RecordingTokenStorage();
        final dio = Dio();

        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) async {
              final token = await tokenStorage.readToken();
              if (token != null && token.isNotEmpty) {
                options.headers['Authorization'] = 'Bearer $token';
              }

              if (options.path == '/auth/firebase/register') {
                expect(options.data, isA<Map>());
                final data = Map<String, dynamic>.from(options.data as Map);
                expect(data['id_token'], 'firebase-register-token');
                expect(data['device_name'], 'iPhone 16');
                expect(
                  data['invitation_token'],
                  List<String>.filled(64, 'a').join(),
                );
                handler.resolve(
                  Response<Map<String, dynamic>>(
                    requestOptions: options,
                    statusCode: 201,
                    data: {
                      'token': 'sanctum-register-token',
                      'token_type': 'Bearer',
                      'user': {
                        'id': 'user-2',
                        'name': 'New Resident',
                        'email': 'new@example.com',
                      },
                    },
                  ),
                );
                return;
              }

              if (options.path == '/auth/me') {
                expect(
                  options.headers['Authorization'],
                  'Bearer sanctum-register-token',
                );
                handler.resolve(
                  Response<Map<String, dynamic>>(
                    requestOptions: options,
                    statusCode: 200,
                    data: {
                      'data': {
                        'user': {
                          'id': 'user-2',
                          'name': 'New Resident',
                          'email': 'new@example.com',
                        },
                        'onboarding_state': 'unassigned',
                        'resident_buildings': const [],
                        'occupancies': const [],
                      },
                    },
                  ),
                );
                return;
              }

              handler.next(options);
            },
          ),
        );

        final service = AuthService(dio: dio, tokenStorage: tokenStorage);
        final session = await service.registerWithFirebase(
          idToken: 'firebase-register-token',
          deviceName: 'iPhone 16',
          invitationToken: List<String>.filled(64, 'a').join(),
        );

        expect(tokenStorage.writes, ['sanctum-register-token']);
        expect(session.user.email, 'new@example.com');
        expect(session.onboardingState, 'unassigned');
      },
    );

    test(
      'signInWithGoogle authenticates and hydrates session on success',
      () async {
        final session = _residentSession();
        final authService = _FakeAuthService(session);
        final federatedService = _FakeFirebaseGoogleAuthService(
          const FirebaseGoogleAuthSuccess(
            idToken: 'firebase-id-token',
            email: 'info@homai.ca',
            displayName: 'Homai Admin',
          ),
        );

        final container = _buildContainer(
          authService: authService,
          federatedService: federatedService,
        );
        addTearDown(container.dispose);

        final result = await container
            .read(authProvider.notifier)
            .signInWithGoogle();

        expect(result, isA<GoogleSignInSuccess>());
        expect(container.read(authProvider).isAuthenticated, isTrue);
        expect(authService.firebaseIdTokens, ['firebase-id-token']);
        expect(federatedService.signOutCalls, 0);
      },
    );

    test(
      'signInWithGoogle handles cancellation without calling backend exchange',
      () async {
        final authService = _FakeAuthService(_residentSession());
        final federatedService = _FakeFirebaseGoogleAuthService(
          const FirebaseGoogleAuthCancelled(),
        );

        final container = _buildContainer(
          authService: authService,
          federatedService: federatedService,
        );
        addTearDown(container.dispose);

        final result = await container
            .read(authProvider.notifier)
            .signInWithGoogle();

        expect(result, isA<GoogleSignInCancelled>());
        expect(authService.firebaseIdTokens, isEmpty);
        expect(federatedService.signOutCalls, 0);
        expect(container.read(authProvider).isAuthenticated, isFalse);
      },
    );

    test(
      'signInWithGoogle signs out federated providers on exchange failure',
      () async {
        final authService = _ThrowingAuthService();
        final federatedService = _FakeFirebaseGoogleAuthService(
          const FirebaseGoogleAuthSuccess(
            idToken: 'firebase-id-token',
            email: 'info@homai.ca',
            displayName: 'Homai Admin',
          ),
        );

        final container = _buildContainer(
          authService: authService,
          federatedService: federatedService,
        );
        addTearDown(container.dispose);

        final result = await container
            .read(authProvider.notifier)
            .signInWithGoogle();

        expect(result, isA<GoogleSignInFailure>());
        expect(federatedService.signOutCalls, 1);
        expect(authService.firebaseIdTokens, ['firebase-id-token']);
        expect(container.read(authProvider).isAuthenticated, isFalse);
      },
    );

    test('signInWithApple authenticates through Firebase exchange', () async {
      final session = _residentSession();
      final authService = _FakeAuthService(session);
      final appleService = _FakeFirebaseAppleAuthService(
        const FirebaseAppleAuthSuccess(
          idToken: 'firebase-apple-token',
          email: 'resident@example.com',
        ),
      );

      final container = _buildContainer(
        authService: authService,
        federatedService: _cancelledGoogleService(),
        appleService: appleService,
      );
      addTearDown(container.dispose);

      final result = await container
          .read(authProvider.notifier)
          .signInWithApple();

      expect(result, isA<AppleSignInSuccess>());
      expect(container.read(authProvider).isAuthenticated, isTrue);
      expect(authService.firebaseIdTokens, ['firebase-apple-token']);
    });

    test(
      'registerWithGoogle exchanges Firebase registration token, clears pending invitation, and hydrates session',
      () async {
        final session = _residentSession();
        final authService = _FakeAuthService(session);
        final federatedService = _FakeFirebaseGoogleAuthService(
          const FirebaseGoogleAuthSuccess(
            idToken: 'firebase-register-token',
            email: 'new@example.com',
            displayName: 'New Resident',
          ),
        );
        final pendingInvitation = _FakePendingInvitationNotifier(
          List<String>.filled(64, 'a').join(),
        );

        final container = _buildContainer(
          authService: authService,
          federatedService: federatedService,
          pendingInvitationNotifier: pendingInvitation,
        );
        addTearDown(container.dispose);

        final error = await container
            .read(authProvider.notifier)
            .registerWithGoogle();

        expect(error, isNull);
        expect(container.read(authProvider).isAuthenticated, isTrue);
        expect(authService.registerIdTokens, ['firebase-register-token']);
        expect(authService.registerInvitationTokens, [
          List<String>.filled(64, 'a').join(),
        ]);
        expect(pendingInvitation.clearCalls, 1);
        expect(container.read(pendingInvitationProvider), isNull);
        expect(federatedService.signOutCalls, 0);
      },
    );

    test(
      'registerWithGoogle handles cancellation without calling backend registration',
      () async {
        final authService = _FakeAuthService(_residentSession());
        final federatedService = _FakeFirebaseGoogleAuthService(
          const FirebaseGoogleAuthCancelled(),
        );

        final container = _buildContainer(
          authService: authService,
          federatedService: federatedService,
        );
        addTearDown(container.dispose);

        final error = await container
            .read(authProvider.notifier)
            .registerWithGoogle();

        expect(error, isNull);
        expect(authService.registerIdTokens, isEmpty);
        expect(federatedService.signOutCalls, 0);
        expect(container.read(authProvider).isAuthenticated, isFalse);
      },
    );

    test(
      'registerWithGoogle signs out federated providers on backend failure',
      () async {
        final authService = _ThrowingRegisterAuthService();
        final federatedService = _FakeFirebaseGoogleAuthService(
          const FirebaseGoogleAuthSuccess(
            idToken: 'firebase-register-token',
            email: 'new@example.com',
            displayName: 'New Resident',
          ),
        );

        final container = _buildContainer(
          authService: authService,
          federatedService: federatedService,
        );
        addTearDown(container.dispose);

        final error = await container
            .read(authProvider.notifier)
            .registerWithGoogle();

        expect(error, isNotNull);
        expect(error?.message, contains('must be verified'));
        expect(federatedService.signOutCalls, 1);
        expect(authService.registerIdTokens, ['firebase-register-token']);
        expect(container.read(authProvider).isAuthenticated, isFalse);
      },
    );

    test(
      'registerWithGoogle surfaces invalid invitation errors safely',
      () async {
        final authService = _ThrowingInvitationRegisterAuthService();
        final federatedService = _FakeFirebaseGoogleAuthService(
          const FirebaseGoogleAuthSuccess(
            idToken: 'firebase-register-token',
            email: 'new@example.com',
            displayName: 'New Resident',
          ),
        );

        final container = _buildContainer(
          authService: authService,
          federatedService: federatedService,
        );
        addTearDown(container.dispose);

        final error = await container
            .read(authProvider.notifier)
            .registerWithGoogle();

        expect(error, isNotNull);
        expect(error?.message, contains('invitation'));
        expect(federatedService.signOutCalls, 1);
        expect(authService.registerIdTokens, ['firebase-register-token']);
        expect(container.read(authProvider).isAuthenticated, isFalse);
      },
    );

    test('registerWithGoogle prevents duplicate concurrent requests', () async {
      final completer = Completer<ResidentSession>();
      final authService = _CompletingRegisterAuthService(completer);
      final federatedService = _FakeFirebaseGoogleAuthService(
        const FirebaseGoogleAuthSuccess(
          idToken: 'firebase-register-token',
          email: 'new@example.com',
          displayName: 'New Resident',
        ),
      );

      final container = _buildContainer(
        authService: authService,
        federatedService: federatedService,
      );
      addTearDown(container.dispose);

      final first = container.read(authProvider.notifier).registerWithGoogle();
      await Future<void>.delayed(Duration.zero);
      final second = await container
          .read(authProvider.notifier)
          .registerWithGoogle();
      completer.complete(_residentSession());
      final firstResult = await first;

      expect(second, isNull);
      expect(firstResult, isNull);
      expect(authService.registerCallCount, 1);
    });

    test('registerWithApple uses Firebase registration endpoint', () async {
      final session = _residentSession();
      final authService = _FakeAuthService(session);
      final appleService = _FakeFirebaseAppleAuthService(
        const FirebaseAppleAuthSuccess(
          idToken: 'firebase-apple-register-token',
          email: 'new@example.com',
        ),
      );

      final container = _buildContainer(
        authService: authService,
        federatedService: _cancelledGoogleService(),
        appleService: appleService,
      );
      addTearDown(container.dispose);

      final error = await container
          .read(authProvider.notifier)
          .registerWithApple();

      expect(error, isNull);
      expect(container.read(authProvider).isAuthenticated, isTrue);
      expect(authService.registerIdTokens, ['firebase-apple-register-token']);
    });

    test('logout clears local session and federated sign-in state', () async {
      final authService = _FakeAuthService(_residentSession());
      final federatedService = _FakeFirebaseGoogleAuthService(
        const FirebaseGoogleAuthSuccess(
          idToken: 'firebase-id-token',
          email: 'info@homai.ca',
          displayName: 'Homai Admin',
        ),
      );

      final container = _buildContainer(
        authService: authService,
        federatedService: federatedService,
      );
      addTearDown(container.dispose);

      await container.read(authProvider.notifier).logout();

      expect(authService.logoutCalls, 1);
      expect(federatedService.signOutCalls, 1);
      expect(container.read(authProvider).isAuthenticated, isFalse);
      expect(container.read(appRoleProvider), AppRole.resident);
      expect(container.read(pendingInvitationProvider), isNull);
      expect(container.read(selectedActiveUnitIdProvider), isNull);
    });
  });
}

ProviderContainer _buildContainer({
  required AuthService authService,
  required _FakeFirebaseGoogleAuthService federatedService,
  FirebaseAppleAuthService? appleService,
  _FakePendingInvitationNotifier? pendingInvitationNotifier,
}) {
  return ProviderContainer(
    overrides: [
      authProvider.overrideWith(
        () => _TestAuthNotifier(
          const AuthSession(status: AuthStatus.unauthenticated),
        ),
      ),
      authServiceProvider.overrideWithValue(authService),
      firebaseGoogleAuthServiceProvider.overrideWithValue(federatedService),
      firebaseAppleAuthServiceProvider.overrideWithValue(
        appleService ??
            _FakeFirebaseAppleAuthService(const FirebaseAppleAuthCancelled()),
      ),
      appRoleStorageProvider.overrideWithValue(_FakeAppRoleStorage()),
      pendingInvitationProvider.overrideWith(
        () => pendingInvitationNotifier ?? _FakePendingInvitationNotifier(),
      ),
      tokenStorageProvider.overrideWithValue(_RecordingTokenStorage()),
    ],
  );
}

_FakeFirebaseGoogleAuthService _cancelledGoogleService() {
  return _FakeFirebaseGoogleAuthService(const FirebaseGoogleAuthCancelled());
}

ResidentSession _residentSession() {
  return ResidentSession.fromJson({
    'user': {'id': 'user-1', 'name': 'Homai Admin', 'email': 'info@homai.ca'},
    'onboarding_state': 'verified_resident',
    'resident_buildings': const [],
    'occupancies': const [],
  });
}

class _TestAuthNotifier extends AuthNotifier {
  _TestAuthNotifier(this._session);

  final AuthSession _session;

  @override
  AuthSession build() => _session;
}

class _FakeAuthService extends AuthService {
  _FakeAuthService(this._session)
    : super(dio: Dio(), tokenStorage: _RecordingTokenStorage());

  final ResidentSession _session;
  final firebaseIdTokens = <String>[];
  final registerIdTokens = <String>[];
  final registerInvitationTokens = <String?>[];
  int logoutCalls = 0;

  @override
  Future<ResidentSession> signInWithFirebase({
    required String idToken,
    String? deviceName,
  }) async {
    firebaseIdTokens.add(idToken);
    return _session;
  }

  @override
  Future<void> logout() async {
    logoutCalls += 1;
  }

  @override
  Future<ResidentSession> registerWithFirebase({
    required String idToken,
    String? deviceName,
    String? invitationToken,
  }) async {
    registerIdTokens.add(idToken);
    registerInvitationTokens.add(invitationToken);
    return _session;
  }
}

class _ThrowingAuthService extends AuthService {
  _ThrowingAuthService()
    : super(dio: Dio(), tokenStorage: _RecordingTokenStorage());

  final firebaseIdTokens = <String>[];

  @override
  Future<ResidentSession> signInWithFirebase({
    required String idToken,
    String? deviceName,
  }) async {
    firebaseIdTokens.add(idToken);
    throw DioException(
      requestOptions: RequestOptions(path: '/auth/firebase/exchange'),
      response: Response<Map<String, dynamic>>(
        requestOptions: RequestOptions(path: '/auth/firebase/exchange'),
        statusCode: 403,
        data: {'message': 'This account is not provisioned for Homai yet.'},
      ),
      type: DioExceptionType.badResponse,
      message: 'Forbidden',
    );
  }

  @override
  Future<void> logout() async {}
}

class _ThrowingRegisterAuthService extends AuthService {
  _ThrowingRegisterAuthService()
    : super(dio: Dio(), tokenStorage: _RecordingTokenStorage());

  final registerIdTokens = <String>[];

  @override
  Future<ResidentSession> signInWithFirebase({
    required String idToken,
    String? deviceName,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<ResidentSession> registerWithFirebase({
    required String idToken,
    String? deviceName,
    String? invitationToken,
  }) async {
    registerIdTokens.add(idToken);
    throw DioException(
      requestOptions: RequestOptions(path: '/auth/firebase/register'),
      response: Response<Map<String, dynamic>>(
        requestOptions: RequestOptions(path: '/auth/firebase/register'),
        statusCode: 422,
        data: {
          'message':
              'The Firebase account email must be verified before registration.',
          'error': 'firebase_registration_email_not_verified',
        },
      ),
      type: DioExceptionType.badResponse,
      message: 'Unprocessable Entity',
    );
  }

  @override
  Future<void> logout() async {}
}

class _ThrowingInvitationRegisterAuthService extends AuthService {
  _ThrowingInvitationRegisterAuthService()
    : super(dio: Dio(), tokenStorage: _RecordingTokenStorage());

  final registerIdTokens = <String>[];

  @override
  Future<ResidentSession> signInWithFirebase({
    required String idToken,
    String? deviceName,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<ResidentSession> registerWithFirebase({
    required String idToken,
    String? deviceName,
    String? invitationToken,
  }) async {
    registerIdTokens.add(idToken);
    throw DioException(
      requestOptions: RequestOptions(path: '/auth/firebase/register'),
      response: Response<Map<String, dynamic>>(
        requestOptions: RequestOptions(path: '/auth/firebase/register'),
        statusCode: 422,
        data: {
          'message': 'The invitation token is invalid.',
          'error': 'invitation_invalid',
        },
      ),
      type: DioExceptionType.badResponse,
      message: 'Unprocessable Entity',
    );
  }

  @override
  Future<void> logout() async {}
}

class _CompletingRegisterAuthService extends AuthService {
  _CompletingRegisterAuthService(this._completer)
    : super(dio: Dio(), tokenStorage: _RecordingTokenStorage());

  final Completer<ResidentSession> _completer;
  int registerCallCount = 0;

  @override
  Future<ResidentSession> signInWithFirebase({
    required String idToken,
    String? deviceName,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<ResidentSession> registerWithFirebase({
    required String idToken,
    String? deviceName,
    String? invitationToken,
  }) async {
    registerCallCount += 1;
    return _completer.future;
  }

  @override
  Future<void> logout() async {}
}

class _FakeFirebaseGoogleAuthService extends FirebaseGoogleAuthService {
  _FakeFirebaseGoogleAuthService(this._outcome)
    : super(
        googleSignInGateway: _NoopGoogleSignInGateway(),
        firebaseAuthGateway: _NoopFirebaseAuthGateway(),
      );

  final FirebaseGoogleAuthOutcome _outcome;
  int signOutCalls = 0;

  @override
  Future<FirebaseGoogleAuthOutcome> signIn() async => _outcome;

  @override
  Future<void> signOut() async {
    signOutCalls += 1;
  }
}

class _FakeFirebaseAppleAuthService extends FirebaseAppleAuthService {
  _FakeFirebaseAppleAuthService(this._outcome)
    : super(appleSignInGateway: _NoopAppleSignInGateway());

  final FirebaseAppleAuthOutcome _outcome;

  @override
  Future<FirebaseAppleAuthOutcome> signIn() async => _outcome;
}

class _NoopAppleSignInGateway implements AppleSignInGateway {
  @override
  Future<FirebaseAppleIdentity?> signIn() async => null;
}

class _NoopGoogleSignInGateway implements GoogleSignInGateway {
  @override
  Future<GoogleSignInIdentity?> signIn() async => null;

  @override
  Future<void> signOut() async {}
}

class _NoopFirebaseAuthGateway implements FirebaseAuthGateway {
  @override
  Future<FirebaseSignedInIdentity> signInWithGoogle({
    required String idToken,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<void> signOut() async {}
}

class _RecordingTokenStorage extends TokenStorage {
  final writes = <String>[];

  @override
  Future<void> deleteToken() async {}

  @override
  Future<String?> readToken() async {
    if (writes.isEmpty) return null;
    return writes.last;
  }

  @override
  Future<void> writeToken(String token) async {
    writes.add(token);
  }
}

class _FakeAppRoleStorage extends AppRoleStorage {
  @override
  Future<void> clear() async {}

  @override
  Future<AppRole?> read() async => AppRole.resident;

  @override
  Future<void> write(AppRole role) async {}
}

class _FakePendingInvitationNotifier extends PendingInvitationNotifier {
  _FakePendingInvitationNotifier([this._initialToken]);

  final String? _initialToken;
  int clearCalls = 0;

  @override
  String? build() => _initialToken;

  @override
  Future<void> clearPending() async {
    clearCalls += 1;
    state = null;
  }
}
