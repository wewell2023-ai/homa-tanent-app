import '../../../models/api_error.dart';
import '../../onboarding/models/resident_session.dart';

sealed class GoogleSignInResult {
  const GoogleSignInResult();
}

final class GoogleSignInSuccess extends GoogleSignInResult {
  const GoogleSignInSuccess(this.session);

  final ResidentSession session;
}

final class GoogleSignInCancelled extends GoogleSignInResult {
  const GoogleSignInCancelled();
}

final class GoogleSignInFailure extends GoogleSignInResult {
  const GoogleSignInFailure(this.error);

  final ApiError error;
}
