import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/operational_feedback.dart';
import '../../../core/theme.dart';
import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_text_field.dart';
import '../../auth/providers/auth_provider.dart';
import '../../onboarding/services/onboarding_service.dart';
import '../../onboarding/utils/unit_claim_flow.dart';

class RequestAccessToUnitScreen extends ConsumerStatefulWidget {
  const RequestAccessToUnitScreen({super.key});

  @override
  ConsumerState<RequestAccessToUnitScreen> createState() =>
      _RequestAccessToUnitScreenState();
}

class _RequestAccessToUnitScreenState
    extends ConsumerState<RequestAccessToUnitScreen> {
  final _unitSearchController = TextEditingController();
  final _noteController = TextEditingController();

  String? _selectedBuildingId;
  String? _selectedUnitId;
  String _selectedRelationship = 'tenant';
  String? _selectedProofType;
  bool? _ownerLivesInUnit;
  bool _submitting = false;
  String? _error;
  List<Map<String, dynamic>> _units = const [];

  static const _relationships = [
    ('owner', 'Owner', 'I own this unit'),
    ('tenant', 'Tenant', 'I rent this unit'),
    ('family_member', 'Family member', 'I live here with family'),
    ('roommate', 'Roommate', 'I share this home with others'),
    ('caregiver', 'Caregiver', 'I live here as a caregiver'),
  ];

  static const _proofTypes = [
    ('ownership', 'Ownership proof'),
    ('tenant_lease', 'Lease agreement'),
    ('occupancy', 'Occupancy validation'),
    ('other', 'Other document'),
  ];

  @override
  void initState() {
    super.initState();
    final buildings =
        ref.read(authProvider).resident?.residentBuildings ?? const [];
    _selectedBuildingId = buildings.isNotEmpty ? buildings.first.id : null;
    _loadUnits();
  }

  @override
  void dispose() {
    _unitSearchController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadUnits() async {
    final buildingId = _selectedBuildingId;
    if (buildingId == null || buildingId.isEmpty) {
      setState(() => _units = const []);
      return;
    }

    try {
      final units = await ref
          .read(onboardingServiceProvider)
          .listBuildingUnits(buildingId);
      if (!mounted) return;
      setState(() {
        _units = units;
        if (_selectedUnitId != null &&
            !_units.any((unit) => unit['id']?.toString() == _selectedUnitId)) {
          _selectedUnitId = null;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _units = const [];
        _error = e.toString();
      });
    }
  }

  List<Map<String, dynamic>> get _filteredUnits {
    final query = _unitSearchController.text.trim().toLowerCase();
    if (query.isEmpty) return _units;
    return _units.where((unit) {
      final number = (unit['unit_number']?.toString() ?? '').toLowerCase();
      return number.contains(query);
    }).toList();
  }

  String _requestedRoleFor(String relationship) {
    return switch (relationship) {
      'owner' => 'owner',
      'tenant' => 'tenant',
      _ => 'resident',
    };
  }

  Future<bool?> _askOwnerLivesInUnit() async {
    return showCupertinoModalPopup<bool>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('Do you currently live in this unit?'),
        message: const Text(
          'This helps us configure your resident access correctly.',
        ),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Yes, I live here'),
          ),
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('No, I rent it to someone else'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final unitId = _selectedUnitId;
    if (unitId == null || unitId.isEmpty) {
      setState(() => _error = 'Please choose a unit first.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    final relationship = _selectedRelationship;
    final requestedRole = _requestedRoleFor(relationship);
    final proofType = _selectedProofType;
    bool? ownerLivesInUnit = _ownerLivesInUnit;

    if (requestedRole == 'owner' && ownerLivesInUnit == null) {
      ownerLivesInUnit = await _askOwnerLivesInUnit();
      if (ownerLivesInUnit == null) {
        if (mounted) {
          setState(() => _submitting = false);
        }
        return;
      }
      if (!mounted) return;
      setState(() => _ownerLivesInUnit = ownerLivesInUnit);
    }

    try {
      await submitUnitClaimOrResume(
        ref: ref,
        unitId: unitId,
        requestedRole: requestedRole,
        relationshipType: relationship,
        proofType: proofType,
        ownerLivesInUnit: ownerLivesInUnit,
        notes: _noteController.text.trim().isEmpty
            ? null
            : _noteController.text.trim(),
      );

      if (!mounted) return;

      if (proofType != null) {
        await pushVerificationDocuments(
          context: context,
          ref: ref,
          unitId: unitId,
          verificationType: proofType,
          postSubmitRoute: RoutePaths.myRequests,
        );
      } else {
        OperationalFeedback.success(ref, 'Request submitted');
        if (mounted) {
          context.go(RoutePaths.myRequests);
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = userFacingClaimErrorMessage(e);
        _submitting = false;
      });
      return;
    }

    if (mounted) {
      setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final buildings =
        ref.watch(authProvider).resident?.residentBuildings ?? const [];
    final filteredUnits = _filteredUnits;

    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground,
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Request access to a unit'),
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: _submitting ? null : () => context.pop(),
          child: const Icon(CupertinoIcons.back),
        ),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            const Text(
              'Request access to a unit',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Pick the building, unit number, and how you relate to it. If you have proof, you can upload it after submitting.',
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (buildings.length > 1) ...[
              const Text(
                'Building',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final building in buildings)
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: () async {
                        setState(() {
                          _selectedBuildingId = building.id;
                          _selectedUnitId = null;
                        });
                        await _loadUnits();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: _selectedBuildingId == building.id
                              ? AppColors.primary.withValues(alpha: 0.10)
                              : CupertinoColors.systemGrey6,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: _selectedBuildingId == building.id
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                        ),
                        child: Text(
                          building.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            AppTextField(
              controller: _unitSearchController,
              label: 'Unit number',
              placeholder: 'Search unit number',
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpacing.md),
            if (filteredUnits.isEmpty)
              const Text(
                'No matching unit found.',
                style: TextStyle(color: AppColors.textSecondary),
              )
            else
              ...filteredUnits.map((unit) {
                final id = unit['id']?.toString() ?? '';
                final number = unit['unit_number']?.toString() ?? 'Unit';
                final selected = _selectedUnitId == id;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: _submitting
                        ? null
                        : () => setState(() => _selectedUnitId = id),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        color: selected
                            ? AppColors.primary.withValues(alpha: 0.08)
                            : CupertinoColors.systemBackground,
                        border: Border.all(
                          color: selected
                              ? AppColors.primary
                              : AppColors.border,
                        ),
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Unit $number',
                          style: TextStyle(
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            const SizedBox(height: AppSpacing.lg),
            const Text(
              'Relationship',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final relationship in _relationships)
                  _ChoiceChip(
                    label: relationship.$2,
                    selected: _selectedRelationship == relationship.$1,
                    onTap: () =>
                        setState(() => _selectedRelationship = relationship.$1),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            const Text(
              'Proof upload',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _ChoiceChip(
                  label: 'Skip for now',
                  selected: _selectedProofType == null,
                  onTap: () => setState(() => _selectedProofType = null),
                ),
                for (final proof in _proofTypes)
                  _ChoiceChip(
                    label: proof.$2,
                    selected: _selectedProofType == proof.$1,
                    onTap: () => setState(() => _selectedProofType = proof.$1),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            const Text(
              'If you select a proof type, you will be taken to document upload after submitting the request.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.lg),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Optional note',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                CupertinoTextField(
                  controller: _noteController,
                  maxLines: 4,
                  placeholder: 'Add context for the reviewer',
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: CupertinoColors.systemBackground,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                _error!,
                style: const TextStyle(color: CupertinoColors.systemRed),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: _submitting ? 'Submitting…' : 'Submit request',
              onPressed: _submitting ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _ChoiceChip extends StatelessWidget {
  const _ChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.10)
              : CupertinoColors.systemGrey6,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: selected ? AppColors.primary : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}
