import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../../shared/json_helpers.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_text_field.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../../../widgets/signed_in_account_bar.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/onboarding_flow_provider.dart';
import '../onboarding_resume.dart';
import '../services/onboarding_service.dart';

class SelectUnitScreen extends ConsumerStatefulWidget {
  const SelectUnitScreen({super.key});

  @override
  ConsumerState<SelectUnitScreen> createState() => _SelectUnitScreenState();
}

class _SelectUnitScreenState extends ConsumerState<SelectUnitScreen> {
  final _floorFilterController = TextEditingController();
  final _unitFilterController = TextEditingController();

  List<Map<String, dynamic>> _units = [];
  bool _loading = true;
  String? _error;
  String? _selectedUnitId;

  @override
  void initState() {
    super.initState();
    ref.read(ownerLivesInUnitProvider.notifier).state = null;
    _loadUnits();
  }

  @override
  void dispose() {
    _floorFilterController.dispose();
    _unitFilterController.dispose();
    super.dispose();
  }

  Future<void> _loadUnits() async {
    final buildingId =
        ref.read(authProvider).resident?.residentBuildings.firstOrNull?.id;
    if (buildingId == null) {
      setState(() {
        _loading = false;
        _error = 'Join a building first.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final units = await ref
          .read(onboardingServiceProvider)
          .listBuildingUnits(buildingId);
      setState(() {
        _units = units;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _filteredUnits {
    final floorQuery = _floorFilterController.text.trim().toLowerCase();
    final unitQuery = _unitFilterController.text.trim().toLowerCase();

    return _units.where((unit) {
      final number =
          (jsonStringOrNull(unit['unit_number']) ?? '').toLowerCase();
      final floor = (jsonStringOrNull(unit['floor']) ?? '').toLowerCase();

      if (floorQuery.isNotEmpty && !floor.contains(floorQuery)) {
        return false;
      }
      if (unitQuery.isNotEmpty && !number.contains(unitQuery)) {
        return false;
      }
      return true;
    }).toList();
  }

  void _onFiltersChanged() {
    setState(() {
      final visibleIds = _filteredUnits
          .map((unit) => jsonString(unit['id']))
          .toSet();
      if (_selectedUnitId != null && !visibleIds.contains(_selectedUnitId)) {
        _selectedUnitId = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final filteredUnits = _filteredUnits;
    final hasActiveFilters = _floorFilterController.text.trim().isNotEmpty ||
        _unitFilterController.text.trim().isNotEmpty;

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Select your unit'),
      ),
      child: SafeArea(
        child: _loading
            ? const Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: LoadingIndicator(
                  variant: LoadingVariant.skeletonList,
                  skeletonRows: 4,
                ),
              )
            : _error != null
                ? ErrorState(message: _error!, onRetry: _loadUnits)
                : _units.isEmpty
                    ? const EmptyState(
                        title: 'No units available',
                        message:
                            'Ask your building manager to add units before you can claim one.',
                      )
                    : Column(
                        children: [
                          const Padding(
                            padding: EdgeInsets.fromLTRB(
                              AppSpacing.md,
                              AppSpacing.md,
                              AppSpacing.md,
                              0,
                            ),
                            child: SignedInAccountBar(),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.md,
                              AppSpacing.md,
                              AppSpacing.md,
                              0,
                            ),
                            child: Column(
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: AppTextField(
                                        controller: _floorFilterController,
                                        label: 'Floor',
                                        placeholder: 'e.g. 3',
                                        keyboardType: TextInputType.text,
                                        autocorrect: false,
                                        onChanged: (_) => _onFiltersChanged(),
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Expanded(
                                      child: AppTextField(
                                        controller: _unitFilterController,
                                        label: 'Unit number',
                                        placeholder: 'e.g. 1204',
                                        keyboardType: TextInputType.text,
                                        autocorrect: false,
                                        onChanged: (_) => _onFiltersChanged(),
                                      ),
                                    ),
                                  ],
                                ),
                                if (hasActiveFilters) ...[
                                  const SizedBox(height: AppSpacing.sm),
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      '${filteredUnits.length} of ${_units.length} units',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          Expanded(
                            child: filteredUnits.isEmpty
                                ? EmptyState(
                                    title: 'No matching units',
                                    message: hasActiveFilters
                                        ? 'Try a different floor or unit number.'
                                        : 'No units match your search.',
                                    actionLabel: hasActiveFilters
                                        ? 'Clear filters'
                                        : null,
                                    onAction: hasActiveFilters
                                        ? () {
                                            _floorFilterController.clear();
                                            _unitFilterController.clear();
                                            _onFiltersChanged();
                                          }
                                        : null,
                                  )
                                : ListView.builder(
                                    padding: const EdgeInsets.all(AppSpacing.md),
                                    itemCount: filteredUnits.length,
                                    itemBuilder: (context, index) {
                                      final unit = filteredUnits[index];
                                      final id = jsonString(unit['id']);
                                      final number =
                                          jsonStringOrNull(unit['unit_number']) ??
                                              id;
                                      final floor =
                                          jsonStringOrNull(unit['floor']);
                                      final selected = _selectedUnitId == id;
                                      return Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: AppSpacing.sm,
                                        ),
                                        child: CupertinoButton(
                                          padding: EdgeInsets.zero,
                                          onPressed: () =>
                                              setState(() => _selectedUnitId = id),
                                          child: Container(
                                            width: double.infinity,
                                            padding: const EdgeInsets.all(
                                              AppSpacing.md,
                                            ),
                                            decoration: BoxDecoration(
                                              color: selected
                                                  ? AppColors.primary.withValues(
                                                      alpha: 0.1,
                                                    )
                                                  : CupertinoColors
                                                      .systemBackground,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              border: Border.all(
                                                color: selected
                                                    ? AppColors.primary
                                                    : AppColors.border,
                                              ),
                                            ),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  'Unit $number',
                                                  style: TextStyle(
                                                    fontWeight: selected
                                                        ? FontWeight.w600
                                                        : FontWeight.w500,
                                                    color: AppColors.textPrimary,
                                                  ),
                                                ),
                                                if (floor != null &&
                                                    floor.isNotEmpty) ...[
                                                  const SizedBox(
                                                    height: AppSpacing.xs,
                                                  ),
                                                  Text(
                                                    'Floor $floor',
                                                    style: const TextStyle(
                                                      fontSize: 13,
                                                      color:
                                                          AppColors.textSecondary,
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            child: AppButton(
                              label: 'Continue',
                              onPressed: _selectedUnitId == null
                                  ? null
                                  : () => context.push(
                                        relationshipPath(_selectedUnitId!),
                                      ),
                            ),
                          ),
                        ],
                      ),
      ),
    );
  }
}
