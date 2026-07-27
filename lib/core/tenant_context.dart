import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'active_building_provider.dart';

/// Tenant headers required by communications and document API routes (C1).
class TenantContext {
  const TenantContext({this.buildingId, this.organizationId});

  final String? buildingId;
  final String? organizationId;

  Map<String, String> toHeaders() {
    final headers = <String, String>{};
    if (buildingId != null && buildingId!.isNotEmpty) {
      headers['X-Building-Id'] = buildingId!;
    }
    if (organizationId != null && organizationId!.isNotEmpty) {
      headers['X-Organization-Id'] = organizationId!;
    }
    return headers;
  }
}

final tenantContextProvider = Provider.autoDispose<TenantContext>((ref) {
  return TenantContext(
    buildingId: ref.watch(activeBuildingIdProvider),
    organizationId: null,
  );
});
