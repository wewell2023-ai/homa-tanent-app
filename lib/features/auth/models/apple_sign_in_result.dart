import '../../../models/api_error.dart';
import '../../onboarding/models/resident_session.dart';

sealed class AppleSignInResult {
  const AppleSignInResult();
}

final class AppleSignInSuccess extends AppleSignInResult {
  const AppleSignInSuccess(this.session);

  final ResidentSession session;
}

final class AppleSignInCancelled extends AppleSignInResult {
  const AppleSignInCancelled();
}

final class AppleSignInFailure extends AppleSignInResult {
  const AppleSignInFailure(this.error);

  final ApiError error;
}
