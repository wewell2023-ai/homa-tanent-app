import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/pending_invitation_storage.dart';

final pendingInvitationStorageProvider =
    Provider<PendingInvitationStorage>((ref) {
  return PendingInvitationStorage();
});

class PendingInvitationNotifier extends Notifier<String?> {
  @override
  String? build() {
    Future.microtask(_hydrateFromStorage);
    return null;
  }

  PendingInvitationStorage get _storage =>
      ref.read(pendingInvitationStorageProvider);

  Future<void> _hydrateFromStorage() async {
    final stored = await _storage.readToken();
    if (stored == null || stored.isEmpty) return;
    if (state != stored) {
      state = stored;
    }
  }

  Future<void> setPending(String token) async {
    final trimmed = token.trim();
    if (trimmed.length != 64) return;
    await _storage.writeToken(trimmed);
    state = trimmed;
  }

  Future<void> clearPending() async {
    await _storage.deleteToken();
    state = null;
  }
}

final pendingInvitationProvider =
    NotifierProvider<PendingInvitationNotifier, String?>(
  PendingInvitationNotifier.new,
);
