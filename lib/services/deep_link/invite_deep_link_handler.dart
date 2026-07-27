import 'dart:io';

import 'package:play_install_referrer/play_install_referrer.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/units/providers/pending_invitation_provider.dart';
import '../../features/units/utils/unit_invite_link_parser.dart';
import '../../routes/route_paths.dart';

const _installReferrerCheckedKey = 'unit_invite_install_referrer_checked';

final inviteDeepLinkHandlerProvider = Provider<InviteDeepLinkHandler>((ref) {
  return InviteDeepLinkHandler(ref);
});

class InviteDeepLinkHandler {
  InviteDeepLinkHandler(this._ref);

  final Ref _ref;

  Future<void> handleUri(GoRouter router, Uri uri) async {
    if (!isConfiguredInviteUri(uri)) {
      return;
    }

    final token = parseUnitInviteTokenFromUri(uri);
    if (token == null) {
      return;
    }

    await _ref.read(pendingInvitationProvider.notifier).setPending(token);

    final target = RoutePaths.joinUnitInvitePath(token);
    final location = _safeMatchedLocation(router);
    if (location == target) {
      return;
    }

    router.go(target);
  }

  Future<void> consumeAndroidInstallReferrer(GoRouter router) async {
    if (!Platform.isAndroid || kIsWeb) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_installReferrerCheckedKey) ?? false) {
      return;
    }

    await prefs.setBool(_installReferrerCheckedKey, true);

    try {
      final details = await PlayInstallReferrer.installReferrer;
      final referrer = details.installReferrer;
      if (referrer == null || referrer.isEmpty) {
        return;
      }

      final params = Uri.splitQueryString(referrer);
      final token = params['unit_invite_token']?.trim();
      if (!_isValidToken(token)) {
        return;
      }

      await _ref.read(pendingInvitationProvider.notifier).setPending(token!);
      await handleUri(
        router,
        Uri(path: RoutePaths.joinUnitInvitePath(token)),
      );
    } catch (error, stackTrace) {
      debugPrint('Install referrer lookup failed: $error\n$stackTrace');
    }
  }

  String _safeMatchedLocation(GoRouter router) {
    try {
      if (router.routerDelegate.currentConfiguration.matches.isEmpty) {
        return '';
      }
      return router.state.matchedLocation;
    } catch (_) {
      return '';
    }
  }
}

bool _isValidToken(String? token) => token != null && token.length == 64;
