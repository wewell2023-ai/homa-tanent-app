import 'package:app_badge_plus/app_badge_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/notifications/providers/notifications_provider.dart';
import '../../features/auth/providers/auth_provider.dart';

final appBadgeServiceProvider = Provider<AppBadgeService>((ref) {
  return AppBadgeService(ref);
});

class AppBadgeService {
  AppBadgeService(this._ref);

  final Ref _ref;

  Future<void> syncFromServer() async {
    final auth = _ref.read(authProvider);
    if (!auth.isAuthenticated) {
      await clear();
      return;
    }

    try {
      final count = await _ref.read(unreadNotificationsCountProvider.future);
      await update(count);
    } catch (_) {
      // Ignore badge sync failures.
    }
  }

  Future<void> update(int count) async {
    final supported = await AppBadgePlus.isSupported();
    if (!supported) return;

    await AppBadgePlus.updateBadge(count <= 0 ? 0 : count);
  }

  Future<void> clear() async {
    final supported = await AppBadgePlus.isSupported();
    if (supported) {
      await AppBadgePlus.updateBadge(0);
    }
  }
}
