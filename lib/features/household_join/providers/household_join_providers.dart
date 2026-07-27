import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/household_join_request.dart';
import '../services/household_join_service.dart';

final myHouseholdJoinRequestProvider =
    FutureProvider.autoDispose<HouseholdJoinRequest?>((ref) async {
  return ref.watch(householdJoinServiceProvider).fetchMyActive();
});

final unitHouseholdJoinRequestsProvider = FutureProvider.autoDispose
    .family<List<HouseholdJoinRequest>, String>((ref, unitId) async {
  return ref.watch(householdJoinServiceProvider).listForUnit(unitId);
});
