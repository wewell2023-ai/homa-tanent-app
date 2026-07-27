import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/auth/models/auth_session.dart';
import '../features/auth/providers/auth_provider.dart';
import '../routes/app_router.dart';
import '../services/deep_link/invite_deep_link_handler.dart';

final appLinksProvider = Provider<AppLinks>((ref) => AppLinks());

class InviteDeepLinkLifecycle extends ConsumerStatefulWidget {
  const InviteDeepLinkLifecycle({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<InviteDeepLinkLifecycle> createState() =>
      _InviteDeepLinkLifecycleState();
}

class _InviteDeepLinkLifecycleState extends ConsumerState<InviteDeepLinkLifecycle> {
  StreamSubscription<Uri>? _linkSubscription;

  @override
  void initState() {
    super.initState();
    Future.microtask(_bootstrapDeepLinks);
  }

  @override
  void dispose() {
    _linkSubscription?.cancel();
    super.dispose();
  }

  Future<void> _bootstrapDeepLinks() async {
    try {
      final appLinks = ref.read(appLinksProvider);
      final handler = ref.read(inviteDeepLinkHandlerProvider);
      final router = ref.read(routerProvider);

      final initialUri = await appLinks.getInitialLink();
      if (initialUri != null) {
        await handler.handleUri(router, initialUri);
      }

      await handler.consumeAndroidInstallReferrer(router);

      _linkSubscription ??= appLinks.uriLinkStream.listen((uri) async {
        if (!mounted) {
          return;
        }

        final auth = ref.read(authProvider);
        if (auth.isLoading) {
          return;
        }

        await ref
            .read(inviteDeepLinkHandlerProvider)
            .handleUri(ref.read(routerProvider), uri);
      });
    } catch (error, stackTrace) {
      debugPrint('Invite deep link bootstrap failed: $error\n$stackTrace');
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthSession>(authProvider, (previous, next) async {
      if (next.isLoading) {
        return;
      }

      await ref
          .read(inviteDeepLinkHandlerProvider)
          .consumeAndroidInstallReferrer(ref.read(routerProvider));
    });

    return widget.child;
  }
}
