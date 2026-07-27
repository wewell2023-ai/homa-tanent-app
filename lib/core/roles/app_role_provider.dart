import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/providers/auth_provider.dart';
import 'app_role.dart';
import 'app_role_storage.dart';
import 'role_resolver.dart';

final appRoleStorageProvider = Provider<AppRoleStorage>((ref) {
  return AppRoleStorage();
});

final availableRolesProvider = Provider<List<AppRole>>((ref) {
  return resolveAvailableRoles(ref.watch(authProvider).resident);
});

final appRoleProvider = NotifierProvider<AppRoleNotifier, AppRole>(
  AppRoleNotifier.new,
);

/// Persists the current shell mode only; resident permissions still come from PropertyAccess.
class AppRoleNotifier extends Notifier<AppRole> {
  @override
  AppRole build() {
    final session = ref.watch(authProvider).resident;
    final available = resolveAvailableRoles(session);
    if (available.isEmpty) {
      return AppRole.resident;
    }

    Future.microtask(_hydrateFromStorage);

    return resolveDefaultRole(session, null);
  }

  Future<void> _hydrateFromStorage() async {
    final session = ref.read(authProvider).resident;
    final stored = await ref.read(appRoleStorageProvider).read();
    final resolved = resolveDefaultRole(session, stored);
    if (state != resolved) {
      state = resolved;
    }
  }

  Future<void> setRole(AppRole role) async {
    final available = ref.read(availableRolesProvider);
    if (!available.contains(role)) return;
    state = role;
    await ref.read(appRoleStorageProvider).write(role);
  }
}
