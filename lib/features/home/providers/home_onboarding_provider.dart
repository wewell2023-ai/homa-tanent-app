import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _residentHomeOnboardingDismissedKey =
    'resident_home_onboarding_dismissed';

final residentHomeOnboardingDismissedProvider =
    AsyncNotifierProvider<ResidentHomeOnboardingController, bool>(
      ResidentHomeOnboardingController.new,
    );

class ResidentHomeOnboardingController extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_residentHomeOnboardingDismissedKey) ?? false;
  }

  Future<void> dismiss() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_residentHomeOnboardingDismissedKey, true);
    state = const AsyncData(true);
  }

  Future<void> reset() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_residentHomeOnboardingDismissedKey);
    state = const AsyncData(false);
  }
}
