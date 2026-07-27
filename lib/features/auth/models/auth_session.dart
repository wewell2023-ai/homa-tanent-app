import '../../onboarding/models/resident_session.dart';

enum AuthStatus {
  initial,
  loading,
  authenticated,
  unauthenticated,
}

class AuthSession {
  const AuthSession({
    required this.status,
    this.resident,
  });

  final AuthStatus status;
  final ResidentSession? resident;

  bool get isAuthenticated =>
      status == AuthStatus.authenticated && resident != null;

  bool get isLoading =>
      status == AuthStatus.initial || status == AuthStatus.loading;

  String get onboardingState =>
      resident?.onboardingState ?? 'unassigned';

  bool get needsOnboarding => resident?.needsOnboarding ?? false;

  bool get isPendingApproval => resident?.isPendingApproval ?? false;

  bool get isVerified => resident?.isVerified ?? false;

  AuthSession copyWith({
    AuthStatus? status,
    ResidentSession? resident,
    bool clearResident = false,
  }) {
    return AuthSession(
      status: status ?? this.status,
      resident: clearResident ? null : (resident ?? this.resident),
    );
  }

  static const initial = AuthSession(status: AuthStatus.initial);
}
