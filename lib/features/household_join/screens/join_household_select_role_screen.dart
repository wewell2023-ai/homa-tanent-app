import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/app_button.dart';
import '../../auth/providers/auth_provider.dart';
import '../services/household_join_service.dart';

class JoinHouseholdSelectRoleScreen extends ConsumerStatefulWidget {
  const JoinHouseholdSelectRoleScreen({
    super.key,
    required this.unitId,
    this.initialRole,
  });

  final String unitId;
  final String? initialRole;

  @override
  ConsumerState<JoinHouseholdSelectRoleScreen> createState() =>
      _JoinHouseholdSelectRoleScreenState();
}

class _JoinHouseholdSelectRoleScreenState
    extends ConsumerState<JoinHouseholdSelectRoleScreen> {
  String? _role;
  bool _submitting = false;
  String? _error;

  static const _roles = [
    ('tenant_member', 'Tenant member', 'I rent this unit with the household'),
    ('resident', 'Resident', 'I live here as a family member or occupant'),
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialRole != null &&
        _roles.any((r) => r.$1 == widget.initialRole)) {
      _role = widget.initialRole;
    }
  }

  Future<void> _submit() async {
    if (_role == null) return;

    final buildingId =
        ref.read(authProvider).resident?.residentBuildings.firstOrNull?.id;
    if (buildingId == null) {
      setState(() => _error = 'Join a building first.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await ref.read(householdJoinServiceProvider).submit(
            buildingId: buildingId,
            unitId: widget.unitId,
            requestedRole: _role!,
          );
      if (!mounted) return;
      context.go(RoutePaths.joinHouseholdWaiting);
    } catch (e) {
      setState(() {
        _error = e.toString();
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final singleRole = widget.initialRole != null;

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(singleRole ? 'Request access' : 'Your role'),
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: _submitting ? null : () => context.pop(),
          child: const Icon(CupertinoIcons.back),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                singleRole
                    ? 'Confirm your request to join this household.'
                    : 'How will you join this household?',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (!singleRole)
                ..._roles.map((entry) {
                  final selected = _role == entry.$1;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: () => setState(() => _role = entry.$1),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entry.$2,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              entry.$3,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                })
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.primary),
                  ),
                  child: Text(
                    _roles.firstWhere((r) => r.$1 == _role).$2,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  _error!,
                  style: const TextStyle(color: CupertinoColors.systemRed),
                ),
              ],
              const Spacer(),
              AppButton(
                label: _submitting ? 'Submitting…' : 'Request to join',
                onPressed: _role == null || _submitting ? null : _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
