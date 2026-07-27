import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../../routes/route_paths.dart';
import '../onboarding_resume.dart';
import '../widgets/onboarding_option_card.dart';

/// Step after unit selection — how the resident lives in the unit.
class RelationshipScreen extends ConsumerStatefulWidget {
  const RelationshipScreen({super.key, required this.unitId});

  final String unitId;

  @override
  ConsumerState<RelationshipScreen> createState() => _RelationshipScreenState();
}

class _RelationshipScreenState extends ConsumerState<RelationshipScreen> {
  void _selectPropertyOwner() {
    unawaited(context.push(RoutePaths.ownerOccupancyPath(widget.unitId)));
  }

  void _selectTenant() {
    context.push(tenantVerifyOptionsPath(widget.unitId));
  }

  void _selectHouseholdMember() {
    context.push(residentJoinOptionsPath(widget.unitId));
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Getting started'),
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => context.pop(),
          child: const Icon(CupertinoIcons.back),
        ),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            const Text(
              'How do you live here?',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppSpacing.lg),
            OnboardingOptionCard(
              title: 'I own this home',
              description: 'You\'re on the title or responsible for the unit.',
              icon: const Icon(
                CupertinoIcons.house_fill,
                size: 24,
                color: AppColors.primary,
              ),
              onTap: _selectPropertyOwner,
            ),
            const SizedBox(height: AppSpacing.sm),
            OnboardingOptionCard(
              title: 'I rent this home',
              description: 'You have a lease or rent this unit.',
              icon: const Icon(
                CupertinoIcons.doc_text_fill,
                size: 24,
                color: AppColors.primary,
              ),
              onTap: _selectTenant,
            ),
            const SizedBox(height: AppSpacing.sm),
            OnboardingOptionCard(
              title: 'I live with someone',
              description: 'You live here with family or roommates.',
              icon: const Icon(
                CupertinoIcons.person_2_fill,
                size: 24,
                color: AppColors.primary,
              ),
              onTap: _selectHouseholdMember,
            ),
          ],
        ),
      ),
    );
  }
}
