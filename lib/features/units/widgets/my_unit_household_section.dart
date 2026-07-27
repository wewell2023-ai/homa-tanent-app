import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/household_providers.dart';
import '../utils/household_ui_context.dart';
import '../widgets/household_product_widgets.dart';

class MyUnitHouseholdSection extends ConsumerWidget {
  const MyUnitHouseholdSection({
    super.key,
    required this.unitId,
    required this.fallbackOwnerName,
  });

  final String unitId;
  final String fallbackOwnerName;

  String? _firstName(String? fullName) {
    if (fullName == null || fullName.trim().isEmpty) return null;
    return fullName.trim().split(RegExp(r'\s+')).first;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membersAsync = ref.watch(householdMembersProvider(unitId));
    final resident = ref.watch(authProvider).resident;

    return membersAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Center(child: CupertinoActivityIndicator()),
      ),
      error: (_, __) => const SizedBox.shrink(),
      data: (members) {
        final ui = HouseholdUiContext.fromSession(
          unitId: unitId,
          members: members,
          resident: resident,
        );
        final manager = ui.currentHouseholdManager;
        final managerName = manager?.name;
        final totalPeople = members.map((m) => m.userId).toSet().length;

        return HouseholdSummaryCard(
          memberCount: totalPeople,
          managerFirstName: _firstName(managerName),
          onTap: () => context.push('/units/$unitId/household'),
        );
      },
    );
  }
}
