import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/unit_claim_request.dart';
import '../services/unit_claim_service.dart';

final pendingUnitClaimsProvider = FutureProvider.autoDispose
    .family<List<UnitClaimRequest>, String>((ref, buildingId) async {
      return ref
          .watch(unitClaimServiceProvider)
          .pending(buildingId: buildingId);
    });

final recentUnitClaimsProvider = FutureProvider.autoDispose
    .family<List<UnitClaimRequest>, String?>((ref, buildingId) async {
      return ref.watch(unitClaimServiceProvider).recent(buildingId: buildingId);
    });

final myUnitClaimsProvider = FutureProvider.autoDispose<List<UnitClaimRequest>>(
  (ref) async {
    return ref.watch(unitClaimServiceProvider).my();
  },
);
