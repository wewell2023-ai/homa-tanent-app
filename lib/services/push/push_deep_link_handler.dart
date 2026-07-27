import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../routes/route_paths.dart';

final pushDeepLinkHandlerProvider = Provider<PushDeepLinkHandler>((ref) {
  return const PushDeepLinkHandler();
});

class PushDeepLinkHandler {
  const PushDeepLinkHandler();

  void navigate(GoRouter router, String? deepLink) {
    if (deepLink == null || deepLink.isEmpty) {
      router.go(RoutePaths.notifications);
      return;
    }

    final path = deepLink.startsWith('/') ? deepLink : '/$deepLink';
    final location = _safeMatchedLocation(router);

    if (path.startsWith('/maintenance/')) {
      if (location == path) return;
      router.push(path);
      return;
    }

    if (path == RoutePaths.announcementsList ||
        path.startsWith('/announcements/')) {
      if (location == path) return;
      router.push(path);
      return;
    }

    if (path.startsWith('/conversations/')) {
      if (location == path) return;
      router.push(path);
      return;
    }

    if (path == RoutePaths.billing || path.startsWith('/billing/')) {
      if (location == path) return;
      router.push(path);
      return;
    }

    if (path == RoutePaths.verifications) {
      if (location == path) return;
      router.push(path);
      return;
    }

    if (path == RoutePaths.notifications) {
      router.go(RoutePaths.notifications);
      return;
    }

    if (path == '/amenities/reservations' || path.startsWith('/amenities/')) {
      if (location == path) return;
      router.push(path);
      return;
    }

    if (path.startsWith('/visitor-parking/')) {
      if (location == path) return;
      router.push(path);
      return;
    }

    if (path == RoutePaths.lostFound || path.startsWith('/lost-found/')) {
      if (location == path) return;
      router.push(path);
      return;
    }

    if (path == '/units' || path.startsWith('/units/')) {
      if (location == path || location.startsWith('/units')) {
        router.go(path);
        return;
      }
      router.push(path);
      return;
    }

    router.go(RoutePaths.notifications);
  }

  String _safeMatchedLocation(GoRouter router) {
    try {
      final matches = router.routerDelegate.currentConfiguration;
      if (matches.matches.isEmpty) {
        return '';
      }
      return router.state.matchedLocation;
    } catch (_) {
      return '';
    }
  }
}
