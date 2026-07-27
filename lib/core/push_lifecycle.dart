import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/auth/models/auth_session.dart';
import '../features/auth/providers/auth_provider.dart';
import '../features/notifications/providers/notifications_provider.dart';
import '../routes/app_router.dart';
import '../services/push/push_providers.dart';
import '../services/push/deep_link_navigator.dart';
import '../services/push/app_badge_service.dart';
import '../services/push/push_notification_service.dart';

class PushLifecycle extends ConsumerStatefulWidget {
  const PushLifecycle({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<PushLifecycle> createState() => _PushLifecycleState();
}

class _PushLifecycleState extends ConsumerState<PushLifecycle> {
  bool _pushReady = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(_bootstrapPush);
  }

  Future<void> _bootstrapPush() async {
    try {
      final push = ref.read(pushNotificationServiceProvider);
      final ready = await push.initialize(
        onTap: (deepLink) {
          ref.read(pendingPushDeepLinkProvider.notifier).state = deepLink;
        },
      );
      if (mounted) {
        setState(() => _pushReady = ready);
      }
      if (ready) {
        await push.handleInitialMessage();
        final auth = ref.read(authProvider);
        if (auth.isAuthenticated) {
          await push.registerWithBackend();
          await ref.read(appBadgeServiceProvider).syncFromServer();
        }
      }
    } catch (e, st) {
      debugPrint('Push bootstrap failed: $e\n$st');
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthSession>(authProvider, (previous, next) async {
      if (!_pushReady) return;

      final push = ref.read(pushNotificationServiceProvider);

      if (next.isAuthenticated && !(previous?.isAuthenticated ?? false)) {
        ref.read(deepLinkNavigatorProvider).resetNavigationDedup();
        await push.registerWithBackend();
        await ref.read(appBadgeServiceProvider).syncFromServer();
      }

      if (!next.isAuthenticated && (previous?.isAuthenticated ?? false)) {
        ref.read(deepLinkNavigatorProvider).resetNavigationDedup();
        ref.read(pendingPushDeepLinkProvider.notifier).state = null;
        await push.unregisterFromBackend();
        await ref.read(appBadgeServiceProvider).clear();
      }
    });

    ref.listen<String?>(pendingPushDeepLinkProvider, (previous, next) async {
      if (next == null || next.isEmpty) return;

      final auth = ref.read(authProvider);
      if (!auth.isAuthenticated || auth.isLoading) return;

      final router = ref.read(routerProvider);
      await ref.read(deepLinkNavigatorProvider).navigateWhenReady(router, next);
      ref.read(pendingPushDeepLinkProvider.notifier).state = null;
    });

    ref.listen(unreadNotificationsCountProvider, (previous, next) {
      next.whenData(
        (count) => ref.read(appBadgeServiceProvider).update(count),
      );
    });

    return widget.child;
  }
}
