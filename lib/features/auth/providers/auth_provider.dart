import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';

import '../../../core/auth_events.dart';
import '../../../core/roles/app_role_provider.dart';
import '../../../core/debug/trace_401.dart';
import '../../../core/debug/auth_debug.dart';
import '../../../core/selected_unit_provider.dart';
import '../../../core/unit_selection_storage.dart';
import '../../../models/api_error.dart';
import '../../../services/api/dio_provider.dart';
import '../models/apple_sign_in_result.dart';
import '../models/auth_session.dart';
import '../models/google_sign_in_result.dart';
import '../../onboarding/models/resident_session.dart';
import '../services/firebase_apple_auth_service.dart';
import '../services/firebase_google_auth_service.dart';
import '../services/auth_service.dart';
import '../../units/providers/pending_invitation_provider.dart';

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(
    dio: ref.watch(dioProvider),
    tokenStorage: ref.watch(tokenStorageProvider),
  );
});

final firebaseGoogleAuthServiceProvider = Provider<FirebaseGoogleAuthService>((
  ref,
) {
  return FirebaseGoogleAuthService(
    googleSignInGateway: GoogleSignInGatewayAdapter(),
    firebaseAuthGateway: FirebaseAuthGatewayAdapter(),
  );
});

final firebaseAppleAuthServiceProvider = Provider<FirebaseAppleAuthService>((
  ref,
) {
  return FirebaseAppleAuthService(
    appleSignInGateway: FirebaseAppleSignInGateway(),
  );
});

final authProvider = NotifierProvider<AuthNotifier, AuthSession>(
  AuthNotifier.new,
);

class AuthNotifier extends Notifier<AuthSession> {
  final ResidentUnitSelectionStorage _unitSelectionStorage =
      ResidentUnitSelectionStorage();
  bool _googleAuthInProgress = false;
  bool _appleAuthInProgress = false;

  @override
  AuthSession build() {
    ref.listen<int>(authEventsProvider, (previous, next) {
      if (previous != next) handleUnauthorized();
    });
    Future.microtask(restoreSession);
    return AuthSession.initial;
  }

  AuthService get _authService => ref.read(authServiceProvider);

  FirebaseGoogleAuthService get _firebaseGoogleAuthService =>
      ref.read(firebaseGoogleAuthServiceProvider);

  FirebaseAppleAuthService get _firebaseAppleAuthService =>
      ref.read(firebaseAppleAuthServiceProvider);

  Future<void> _markUnauthenticated() async {
    state = const AuthSession(status: AuthStatus.unauthenticated);
    ref.read(selectedActiveUnitIdProvider.notifier).state = null;
  }

  String? _resolveActiveBuildingId(ResidentSession? session) {
    if (session == null) return null;

    if (session.activeBuildingId != null &&
        session.activeBuildingId!.isNotEmpty) {
      return session.activeBuildingId;
    }

    for (final occupancy in session.occupancies) {
      if (occupancy.buildingId != null && occupancy.buildingId!.isNotEmpty) {
        return occupancy.buildingId;
      }
    }

    for (final building in session.residentBuildings) {
      if (building.id.isNotEmpty) return building.id;
    }

    return null;
  }

  Future<void> _syncSelectedUnit(ResidentSession? session) async {
    if (session == null) {
      ref.read(selectedActiveUnitIdProvider.notifier).state = null;
      return;
    }

    final buildingId = _resolveActiveBuildingId(session);
    if (buildingId == null || buildingId.isEmpty) {
      ref.read(selectedActiveUnitIdProvider.notifier).state = null;
      return;
    }

    final selectedUnitId = await _unitSelectionStorage.read(
      userId: session.user.id,
      buildingId: buildingId,
    );
    if (selectedUnitId == null || selectedUnitId.isEmpty) {
      ref.read(selectedActiveUnitIdProvider.notifier).state = null;
      return;
    }

    final matchesBuilding = session.occupancies.any(
      (occupancy) =>
          occupancy.unitId == selectedUnitId &&
          occupancy.buildingId == buildingId,
    );
    ref.read(selectedActiveUnitIdProvider.notifier).state = matchesBuilding
        ? selectedUnitId
        : null;
  }

  Future<void> restoreSession() async {
    if (state.status == AuthStatus.loading) return;
    if (state.isAuthenticated) return;

    state = state.copyWith(status: AuthStatus.loading);

    try {
      final token = await ref.read(tokenStorageProvider).readToken();
      if (kDebugMode) {
        debugPrint(
          '[AUTH] restoreSession token present=${token != null && token.isNotEmpty}',
        );
      }
      if (token == null || token.isEmpty) {
        try {
          debugPrint('[AUTH_UPDATE] onboarding=null');
          debugPrint('[AUTH_UPDATE] source=restoreSession (no token)');
        } catch (_) {}
        state = const AuthSession(status: AuthStatus.unauthenticated);
        return;
      }

      if (kDebugMode) debugPrint('[AUTH] restoreSession calling /auth/me');
      final session = await _authService.fetchMe().timeout(
        const Duration(seconds: 10),
        onTimeout: () => throw DioException(
          requestOptions: RequestOptions(path: '/auth/me'),
          type: DioExceptionType.receiveTimeout,
        ),
      );
      if (kDebugMode)
        debugPrint(
          '[AUTH] restoreSession fetched onboarding_state=${session.onboardingState}',
        );
      try {
        debugPrint('[AUTH_UPDATE] onboarding=${session.onboardingState}');
        debugPrint('[AUTH_UPDATE] source=restoreSession');
      } catch (_) {}
      await _syncSelectedUnit(session);
      state = AuthSession(status: AuthStatus.authenticated, resident: session);
    } on DioException catch (error, stackTrace) {
      logDioException(error, stackTrace);
      log401Trace('AuthNotifier.restoreSession', error, stackTrace: stackTrace);
      if (error.response?.statusCode == 401) {
        await ref.read(tokenStorageProvider).deleteToken();
      }
      try {
        debugPrint('[AUTH_UPDATE] onboarding=null');
        debugPrint('[AUTH_UPDATE] source=restoreSession (error)');
      } catch (_) {}
      state = const AuthSession(status: AuthStatus.unauthenticated);
      ref.read(selectedActiveUnitIdProvider.notifier).state = null;
    } catch (_) {
      try {
        debugPrint('[AUTH_UPDATE] onboarding=null');
        debugPrint('[AUTH_UPDATE] source=restoreSession (exception)');
      } catch (_) {}
      state = const AuthSession(status: AuthStatus.unauthenticated);
      ref.read(selectedActiveUnitIdProvider.notifier).state = null;
    }
  }

  Future<ResidentSession?> refreshSession() async {
    if (!state.isAuthenticated) return null;
    try {
      if (kDebugMode) debugPrint('[AUTH] refreshSession calling /auth/me');
      final session = await _authService.fetchMe();
      if (kDebugMode)
        debugPrint(
          '[AUTH] refreshSession fetched onboarding_state=${session.onboardingState}; needsOnboarding=${session.needsOnboarding}; isPending=${session.isPendingApproval}; isVerified=${session.isVerified}; resident_buildings=${session.residentBuildings.length}; occupancies=${session.occupancies.length}',
        );
      try {
        debugPrint('[AUTH_UPDATE] onboarding=${session.onboardingState}');
        debugPrint('[AUTH_UPDATE] source=refreshSession');
      } catch (_) {}
      await _syncSelectedUnit(session);
      state = AuthSession(status: AuthStatus.authenticated, resident: session);
      if (kDebugMode)
        debugPrint('[AUTH] refreshSession updated auth state to authenticated');
      return session;
    } on DioException catch (error, stackTrace) {
      logDioException(error, stackTrace);
      log401Trace('AuthNotifier.refreshSession', error, stackTrace: stackTrace);
      if (error.response?.statusCode == 401) {
        await ref.read(tokenStorageProvider).deleteToken();
        try {
          debugPrint('[AUTH_UPDATE] onboarding=null');
          debugPrint('[AUTH_UPDATE] source=refreshSession (401)');
        } catch (_) {}
        state = const AuthSession(status: AuthStatus.unauthenticated);
        ref.read(selectedActiveUnitIdProvider.notifier).state = null;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<ApiError?> login({
    required String email,
    required String password,
  }) async {
    try {
      if (kDebugMode) debugPrint('[AUTH] login() calling AuthService.login');
      final session = await _authService.login(
        email: email,
        password: password,
      );
      try {
        debugPrint('[AUTH_UPDATE] onboarding=${session.onboardingState}');
        debugPrint('[AUTH_UPDATE] source=login');
      } catch (_) {}
      await _syncSelectedUnit(session);
      state = AuthSession(status: AuthStatus.authenticated, resident: session);
      if (kDebugMode)
        debugPrint('[AUTH] login() updated auth state to authenticated');
      return null;
    } on DioException catch (error, stackTrace) {
      logDioException(error, stackTrace);
      log401Trace('AuthNotifier.login', error, stackTrace: stackTrace);
      return mapDioException(error);
    } catch (error) {
      return ApiError(message: error.toString());
    }
  }

  Future<ApiError?> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    try {
      final session = await _authService.register(
        name: name,
        email: email,
        password: password,
        passwordConfirmation: passwordConfirmation,
      );
      try {
        debugPrint('[AUTH_UPDATE] onboarding=${session.onboardingState}');
        debugPrint('[AUTH_UPDATE] source=register');
      } catch (_) {}
      await _syncSelectedUnit(session);
      state = AuthSession(status: AuthStatus.authenticated, resident: session);
      return null;
    } on DioException catch (error, stackTrace) {
      logDioException(error, stackTrace);
      log401Trace('AuthNotifier.register', error, stackTrace: stackTrace);
      return mapDioException(error);
    } catch (error) {
      return ApiError(message: error.toString());
    }
  }

  Future<GoogleSignInResult> signInWithGoogle() async {
    if (_googleAuthInProgress) {
      return const GoogleSignInCancelled();
    }

    _googleAuthInProgress = true;

    try {
      final federatedOutcome = await _firebaseGoogleAuthService.signIn();

      if (federatedOutcome is FirebaseGoogleAuthCancelled) {
        return const GoogleSignInCancelled();
      }

      if (federatedOutcome is FirebaseGoogleAuthFailure) {
        await _signOutFederatedProviders();
        return GoogleSignInFailure(ApiError(message: federatedOutcome.message));
      }

      final success = federatedOutcome as FirebaseGoogleAuthSuccess;
      try {
        final session = await _authService.signInWithFirebase(
          idToken: success.idToken,
        );
        try {
          debugPrint('[AUTH_UPDATE] onboarding=${session.onboardingState}');
          debugPrint('[AUTH_UPDATE] source=googleSignIn');
        } catch (_) {}
        await _syncSelectedUnit(session);
        state = AuthSession(
          status: AuthStatus.authenticated,
          resident: session,
        );
        return GoogleSignInSuccess(session);
      } on DioException catch (error, stackTrace) {
        logDioException(error, stackTrace);
        log401Trace(
          'AuthNotifier.signInWithGoogle',
          error,
          stackTrace: stackTrace,
        );
        await _signOutFederatedProviders();
        return GoogleSignInFailure(mapDioException(error));
      } catch (error) {
        await _signOutFederatedProviders();
        return GoogleSignInFailure(ApiError(message: error.toString()));
      }
    } finally {
      _googleAuthInProgress = false;
    }
  }

  Future<ApiError?> registerWithGoogle() async {
    if (_googleAuthInProgress) {
      return null;
    }

    _googleAuthInProgress = true;
    state = state.copyWith(status: AuthStatus.loading);

    try {
      final federatedOutcome = await _firebaseGoogleAuthService.signIn();

      if (federatedOutcome is FirebaseGoogleAuthCancelled) {
        await _markUnauthenticated();
        return null;
      }

      if (federatedOutcome is FirebaseGoogleAuthFailure) {
        await _signOutFederatedProviders();
        await _markUnauthenticated();
        return ApiError(message: federatedOutcome.message);
      }

      final success = federatedOutcome as FirebaseGoogleAuthSuccess;
      final invitationToken = ref.read(pendingInvitationProvider);

      try {
        final session = await _authService.registerWithFirebase(
          idToken: success.idToken,
          invitationToken: invitationToken,
        );

        if (invitationToken != null && invitationToken.trim().isNotEmpty) {
          await ref.read(pendingInvitationProvider.notifier).clearPending();
        }

        try {
          debugPrint('[AUTH_UPDATE] onboarding=${session.onboardingState}');
          debugPrint('[AUTH_UPDATE] source=googleRegister');
        } catch (_) {}
        await _syncSelectedUnit(session);
        state = AuthSession(
          status: AuthStatus.authenticated,
          resident: session,
        );
        return null;
      } on DioException catch (error, stackTrace) {
        logDioException(error, stackTrace);
        log401Trace(
          'AuthNotifier.registerWithGoogle',
          error,
          stackTrace: stackTrace,
        );
        await _signOutFederatedProviders();
        await _markUnauthenticated();
        return mapDioException(error);
      } catch (error) {
        await _signOutFederatedProviders();
        await _markUnauthenticated();
        return ApiError(message: error.toString());
      }
    } finally {
      if (!state.isAuthenticated) {
        state = const AuthSession(status: AuthStatus.unauthenticated);
      }
      _googleAuthInProgress = false;
    }
  }

  Future<AppleSignInResult> signInWithApple() async {
    if (_appleAuthInProgress) {
      return const AppleSignInCancelled();
    }

    _appleAuthInProgress = true;

    try {
      final federatedOutcome = await _firebaseAppleAuthService.signIn();

      if (federatedOutcome is FirebaseAppleAuthCancelled) {
        return const AppleSignInCancelled();
      }

      if (federatedOutcome is FirebaseAppleAuthFailure) {
        await _signOutFederatedProviders();
        return AppleSignInFailure(ApiError(message: federatedOutcome.message));
      }

      final success = federatedOutcome as FirebaseAppleAuthSuccess;
      try {
        final session = await _authService.signInWithFirebase(
          idToken: success.idToken,
        );
        await _syncSelectedUnit(session);
        state = AuthSession(
          status: AuthStatus.authenticated,
          resident: session,
        );
        return AppleSignInSuccess(session);
      } on DioException catch (error, stackTrace) {
        logDioException(error, stackTrace);
        log401Trace(
          'AuthNotifier.signInWithApple',
          error,
          stackTrace: stackTrace,
        );
        await _signOutFederatedProviders();
        return AppleSignInFailure(mapDioException(error));
      } catch (error) {
        await _signOutFederatedProviders();
        return AppleSignInFailure(ApiError(message: error.toString()));
      }
    } finally {
      _appleAuthInProgress = false;
    }
  }

  Future<ApiError?> registerWithApple() async {
    if (_appleAuthInProgress) {
      return null;
    }

    _appleAuthInProgress = true;
    state = state.copyWith(status: AuthStatus.loading);

    try {
      final federatedOutcome = await _firebaseAppleAuthService.signIn();

      if (federatedOutcome is FirebaseAppleAuthCancelled) {
        await _markUnauthenticated();
        return null;
      }

      if (federatedOutcome is FirebaseAppleAuthFailure) {
        await _signOutFederatedProviders();
        await _markUnauthenticated();
        return ApiError(message: federatedOutcome.message);
      }

      final success = federatedOutcome as FirebaseAppleAuthSuccess;
      final invitationToken = ref.read(pendingInvitationProvider);

      try {
        final session = await _authService.registerWithFirebase(
          idToken: success.idToken,
          invitationToken: invitationToken,
        );

        if (invitationToken != null && invitationToken.trim().isNotEmpty) {
          await ref.read(pendingInvitationProvider.notifier).clearPending();
        }

        await _syncSelectedUnit(session);
        state = AuthSession(
          status: AuthStatus.authenticated,
          resident: session,
        );
        return null;
      } on DioException catch (error, stackTrace) {
        logDioException(error, stackTrace);
        log401Trace(
          'AuthNotifier.registerWithApple',
          error,
          stackTrace: stackTrace,
        );
        await _signOutFederatedProviders();
        await _markUnauthenticated();
        return mapDioException(error);
      } catch (error) {
        await _signOutFederatedProviders();
        await _markUnauthenticated();
        return ApiError(message: error.toString());
      }
    } finally {
      if (!state.isAuthenticated) {
        state = const AuthSession(status: AuthStatus.unauthenticated);
      }
      _appleAuthInProgress = false;
    }
  }

  Future<void> logout() async {
    try {
      await _authService.logout();
    } finally {
      await _signOutFederatedProviders();
      await ref.read(appRoleStorageProvider).clear();
      await ref.read(pendingInvitationProvider.notifier).clearPending();
      try {
        debugPrint('[AUTH_UPDATE] onboarding=null');
        debugPrint('[AUTH_UPDATE] source=logout');
      } catch (_) {}
      state = const AuthSession(status: AuthStatus.unauthenticated);
      ref.read(selectedActiveUnitIdProvider.notifier).state = null;
    }
  }

  void handleUnauthorized() {
    try {
      debugPrint('[AUTH_UPDATE] onboarding=null');
      debugPrint('[AUTH_UPDATE] source=handleUnauthorized');
    } catch (_) {}
    state = const AuthSession(status: AuthStatus.unauthenticated);
    ref.read(selectedActiveUnitIdProvider.notifier).state = null;
  }

  Future<void> _signOutFederatedProviders() async {
    try {
      await _firebaseGoogleAuthService.signOut();
    } catch (_) {}
  }
}
