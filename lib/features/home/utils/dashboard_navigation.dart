import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../routes/route_paths.dart';

/// Maps API deep-link paths to GoRouter navigation.
void navigateResidentDeepLink(BuildContext context, String deepLink) {
  if (deepLink.isEmpty) return;

  final path = deepLink.startsWith('/') ? deepLink : '/$deepLink';

  if (path == RoutePaths.chat || path == RoutePaths.myUnit) {
    context.go(RoutePaths.myUnit);
    return;
  }

  if (path == RoutePaths.notifications ||
      path == RoutePaths.announcementsList ||
      path == RoutePaths.billing ||
      path == RoutePaths.verifications ||
      path == RoutePaths.maintenance ||
      path == RoutePaths.units ||
      path == RoutePaths.pendingApproval) {
    context.push(path);
    return;
  }

  if (path.startsWith('/billing')) {
    context.push(RoutePaths.billing);
    return;
  }

  context.push(path);
}
