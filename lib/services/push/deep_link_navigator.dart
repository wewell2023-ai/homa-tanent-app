import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/providers/auth_provider.dart';
import '../../features/notifications/providers/notifications_provider.dart';
import '../../routes/route_paths.dart';
import '../api/dio_provider.dart';
import 'push_deep_link_handler.dart';
import 'push_providers.dart';

final deepLinkNavigatorProvider = Provider<DeepLinkNavigator>((ref) {
  return DeepLinkNavigator(ref);
});

class DeepLinkNavigator {
  DeepLinkNavigator(this._ref);

  final Ref _ref;
  String? _lastNavigatedPath;

  void resetNavigationDedup() {
    _lastNavigatedPath = null;
  }

  Future<void> navigateWhenReady(GoRouter router, String? deepLink) async {
    if (deepLink == null || deepLink.isEmpty) {
      _goAlertsTab(router);
      return;
    }

    final path = deepLink.startsWith('/') ? deepLink : '/$deepLink';

    if (_lastNavigatedPath == path) {
      return;
    }

    final auth = _ref.read(authProvider);
    if (!auth.isAuthenticated || auth.isLoading) {
      _ref.read(pendingPushDeepLinkProvider.notifier).state = path;
      return;
    }

    if (auth.needsOnboarding || !auth.isVerified) {
      _goAlertsTab(router);
      return;
    }

    final exists = await _resolveExists(path);
    if (!exists) {
      _lastNavigatedPath = path;
      router.push(
        RoutePaths.resourceUnavailable,
        extra: {'path': path, 'reason': 'not_found'},
      );
      _ref.invalidate(unreadNotificationsCountProvider);
      return;
    }

    _lastNavigatedPath = path;
    _ref.read(pushDeepLinkHandlerProvider).navigate(router, path);
    _ref.invalidate(unreadNotificationsCountProvider);
  }

  Future<bool> _resolveExists(String path) async {
    try {
      final dio = _ref.read(dioProvider);
      final response = await dio.get<Map<String, dynamic>>(
        '/notifications/resolve-deep-link',
        queryParameters: {'path': path},
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return data['exists'] as bool? ?? true;
      }
    } catch (_) {
      return true;
    }
    return true;
  }

  void _goAlertsTab(GoRouter router) {
    router.go(RoutePaths.notifications);
  }
}
