import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/operational_feedback.dart';
import '../../../core/theme.dart';
import '../../../design_system/design_system.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_text_field.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../models/primary_tenant_slot_model.dart';
import '../services/primary_tenant_slot_service.dart';
import '../widgets/household_invite_share_card.dart';
import '../widgets/occupancy_lifecycle_badge.dart';
import '../utils/unit_invite_error_mapper.dart';

const _primaryTenantPermissionSpecs = [
  _PrimaryTenantPermissionSpec(
    key: 'services.amenities.reserve',
    label: 'Reserve amenities',
  ),
  _PrimaryTenantPermissionSpec(
    key: 'services.guest_suite.reserve',
    label: 'Reserve guest suite',
  ),
  _PrimaryTenantPermissionSpec(
    key: 'services.visitor_parking.reserve',
    label: 'Reserve visitor parking',
  ),
  _PrimaryTenantPermissionSpec(
    key: 'services.packages.view',
    label: 'View packages',
  ),
  _PrimaryTenantPermissionSpec(
    key: 'services.maintenance.create',
    label: 'Create maintenance requests',
  ),
  _PrimaryTenantPermissionSpec(
    key: 'community.post',
    label: 'Post in community',
  ),
  _PrimaryTenantPermissionSpec(
    key: 'community.comment',
    label: 'Comment in community',
  ),
  _PrimaryTenantPermissionSpec(
    key: 'documents.household.upload',
    label: 'Upload household documents',
  ),
];

class PrimaryTenantInviteScreen extends ConsumerStatefulWidget {
  const PrimaryTenantInviteScreen({super.key, required this.unitId});

  final String unitId;

  @override
  ConsumerState<PrimaryTenantInviteScreen> createState() =>
      _PrimaryTenantInviteScreenState();
}

class _PrimaryTenantInviteScreenState
    extends ConsumerState<PrimaryTenantInviteScreen> {
  final _emailController = TextEditingController();
  final _notesController = TextEditingController();
  DateTime? _startDate;
  DateTime? _endDate;
  String _termType = primaryTenantTermTypeValues.first;
  Map<String, bool> _permissionValues = {};
  String? _loadedSnapshot;
  bool _isDirty = false;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _applySlotDraft(PrimaryTenantSlot slot) {
    final shouldHydrate = !_isDirty && slot.updatedAt != _loadedSnapshot;
    if (!shouldHydrate) {
      return;
    }

    _emailController.text = slot.recipientEmail ?? '';
    _notesController.text = slot.draftNotes ?? '';
    _startDate = _parseDate(slot.occupancyStartDate);
    _endDate = _parseDate(slot.occupancyEndDate);
    _termType = slot.termType ?? primaryTenantTermTypeValues.first;
    _permissionValues = _permissionValuesFromSlot(slot);
    _loadedSnapshot = slot.updatedAt;
    _error = null;
  }

  DateTime? _parseDate(String? value) {
    if (value == null || value.isEmpty) return null;
    return DateTime.tryParse(value);
  }

  String _formatDate(DateTime? value) {
    if (value == null) return 'Select date';
    final date = value.toIso8601String().split('T').first;
    return date;
  }

  Map<String, bool> _permissionValuesFromSlot(PrimaryTenantSlot slot) {
    final values = {
      for (final spec in _primaryTenantPermissionSpecs) spec.key: true,
    };
    for (final permission in slot.draftPermissions) {
      values[permission.permission] = permission.granted;
    }
    return values;
  }

  List<Map<String, dynamic>> _permissionPayload() {
    return _permissionValues.entries
        .map((entry) => {'permission': entry.key, 'granted': entry.value})
        .toList();
  }

  String _labelForTermType(String termType) {
    return switch (termType) {
      'fixed_term' => 'Fixed term',
      'month_to_month' => 'Month-to-month',
      'permanent' => 'Permanent',
      _ => termType.replaceAll('_', ' '),
    };
  }

  String _labelForLifecycle(String lifecycle) {
    return switch (lifecycle) {
      'pending' => 'Pending',
      'active' => 'Active',
      'moving_out' => 'Moving out',
      'expired' => 'Expired',
      'ended' => 'Ended',
      _ => lifecycle.replaceAll('_', ' '),
    };
  }

  Future<void> _showManagerHelpDialog() async {
    await showCupertinoDialog<void>(
      context: context,
      builder: (dialogContext) {
        return CupertinoAlertDialog(
          title: const Text('Contact building manager'),
          content: const Text(
            'A building manager must approve an early tenant replacement before the new start date can be used.',
          ),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  Future<DateTime?> _pickDate(DateTime? initial) async {
    DateTime selected = initial ?? DateTime.now();
    return showCupertinoModalPopup<DateTime>(
      context: context,
      builder: (ctx) {
        return CupertinoPopupSurface(
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 360,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.md,
                      AppSpacing.md,
                      AppSpacing.sm,
                    ),
                    child: Row(
                      children: [
                        CupertinoButton(
                          padding: EdgeInsets.zero,
                          onPressed: () => Navigator.of(ctx).pop(),
                          child: const Text('Cancel'),
                        ),
                        const Spacer(),
                        CupertinoButton(
                          padding: EdgeInsets.zero,
                          onPressed: () => Navigator.of(ctx).pop(selected),
                          child: const Text('Done'),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: CupertinoDatePicker(
                      mode: CupertinoDatePickerMode.date,
                      initialDateTime: selected,
                      minimumDate: DateTime.now().subtract(
                        const Duration(days: 3650),
                      ),
                      maximumDate: DateTime.now().add(
                        const Duration(days: 3650),
                      ),
                      onDateTimeChanged: (value) {
                        selected = value;
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _editStartDate() async {
    FocusScope.of(context).unfocus();
    final picked = await _pickDate(_startDate ?? DateTime.now());
    if (picked == null || !mounted) return;
    setState(() {
      _startDate = picked;
      _isDirty = true;
    });
  }

  Future<void> _editEndDate() async {
    FocusScope.of(context).unfocus();
    final picked = await _pickDate(_endDate ?? _startDate ?? DateTime.now());
    if (picked == null || !mounted) return;
    setState(() {
      _endDate = picked;
      _isDirty = true;
    });
  }

  Future<void> _saveDraft({required bool sendInvitation}) async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      setState(() => _error = 'Tenant email is required.');
      return;
    }
    if (_startDate == null) {
      setState(() => _error = 'Occupancy start date is required.');
      return;
    }
    if (_termType == 'fixed_term' && _endDate == null) {
      setState(
        () => _error = 'Occupancy end date is required for a fixed term.',
      );
      return;
    }

    final service = ref.read(primaryTenantSlotServiceProvider);
    final payload = <String, dynamic>{
      'recipient_email': email,
      'occupancy_start_date': _formatDate(_startDate),
      'term_type': _termType,
      'draft_notes': _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      'draft_permissions': _permissionPayload(),
      if (_termType == 'fixed_term' && _endDate != null)
        'occupancy_end_date': _formatDate(_endDate),
      if (_termType != 'fixed_term') 'occupancy_end_date': null,
    };

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final slot = await service.updateSlot(
        unitId: widget.unitId,
        data: payload,
      );

      if (sendInvitation) {
        final result = await service.generateInvitation(unitId: widget.unitId);
        ref.invalidate(primaryTenantSlotProvider(widget.unitId));
        await ref.read(primaryTenantSlotProvider(widget.unitId).future);
        if (!mounted) return;
        setState(() {
          _submitting = false;
          _isDirty = false;
          _loadedSnapshot = result.slot.updatedAt ?? slot.updatedAt;
        });
        OperationalFeedback.success(ref, 'Primary tenant invitation generated');
        return;
      }

      ref.invalidate(primaryTenantSlotProvider(widget.unitId));
      await ref.read(primaryTenantSlotProvider(widget.unitId).future);
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _isDirty = false;
        _loadedSnapshot = slot.updatedAt;
      });
      OperationalFeedback.success(ref, 'Primary tenant slot saved');
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = tenantInviteErrorMessage(error);
      });
    }
  }

  Future<void> _resendInvitation() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref
          .read(primaryTenantSlotServiceProvider)
          .resendInvitation(widget.unitId);
      ref.invalidate(primaryTenantSlotProvider(widget.unitId));
      await ref.read(primaryTenantSlotProvider(widget.unitId).future);
      if (!mounted) return;
      setState(() => _submitting = false);
      OperationalFeedback.success(ref, 'Primary tenant invitation resent');
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _cancelInvitation() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref
          .read(primaryTenantSlotServiceProvider)
          .cancelInvitation(widget.unitId);
      ref.invalidate(primaryTenantSlotProvider(widget.unitId));
      await ref.read(primaryTenantSlotProvider(widget.unitId).future);
      if (!mounted) return;
      setState(() => _submitting = false);
      OperationalFeedback.success(ref, 'Primary tenant invitation cancelled');
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = error.toString();
      });
    }
  }

  Widget _stateBanner(PrimaryTenantSlot slot) {
    if (slot.currentOccupancy != null &&
        !slot.currentOccupancy!.isOperational &&
        slot.occupancyStartDate != null) {
      return _InfoBanner(
        title: 'Tenant accepted',
        message: 'Access starts on ${slot.occupancyStartDate}.',
      );
    }

    if (slot.isMovingOut) {
      return _InfoBanner(
        title: 'Moving out',
        message: 'Primary tenant is in a move-out lifecycle state.',
      );
    }

    if (slot.isOccupied) {
      return _InfoBanner(
        title: 'Occupied',
        message: 'Primary tenant is operational in this unit.',
      );
    }

    if (slot.isInvitationPending) {
      return _InfoBanner(
        title: 'Invitation pending',
        message: 'Share the invitation link or QR code with the tenant.',
      );
    }

    return _InfoBanner(
      title: _labelForLifecycle(slot.slotState.value),
      message: 'Configure the invite details and send the invitation.',
    );
  }

  Widget _draftEditor(PrimaryTenantSlot slot) {
    final hideEditor =
        slot.isInvitationPending ||
        slot.isAccepted ||
        slot.isOccupied ||
        slot.isMovingOut;
    if (hideEditor) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Primary tenant details',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppTextField(
          controller: _emailController,
          label: 'Tenant email',
          placeholder: 'tenant@example.com',
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          onChanged: (_) => setState(() => _isDirty = true),
        ),
        const SizedBox(height: AppSpacing.md),
        _DateField(
          label: 'Occupancy start date',
          value: _formatDate(_startDate),
          onTap: _editStartDate,
        ),
        const SizedBox(height: AppSpacing.md),
        _TermTypeSelector(
          value: _termType,
          onChanged: (value) {
            setState(() {
              _termType = value;
              _isDirty = true;
              if (_termType != 'fixed_term') {
                _endDate = null;
              }
            });
          },
        ),
        if (_termType == 'fixed_term') ...[
          const SizedBox(height: AppSpacing.md),
          _DateField(
            label: 'Occupancy end date',
            value: _formatDate(_endDate),
            onTap: _editEndDate,
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        Text(
          'Notes',
          style: AppTypography.label.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.sm),
        CupertinoTextField(
          controller: _notesController,
          onChanged: (_) => setState(() => _isDirty = true),
          minLines: 3,
          maxLines: 5,
          placeholder: 'Add any handoff notes or lease details.',
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.border),
            boxShadow: AppShadows.sm,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Permission toggles',
          style: AppTypography.label.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.sm),
        _PermissionList(
          values: _permissionValues,
          onChanged: (key, value) {
            setState(() {
              _permissionValues[key] = value;
              _isDirty = true;
            });
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        AppButton(
          label: slot.slotState == PrimaryTenantSlotState.configured
              ? 'Send invitation'
              : 'Save draft',
          isLoading: _submitting,
          onPressed: _submitting
              ? null
              : () => _saveDraft(
                  sendInvitation:
                      slot.slotState == PrimaryTenantSlotState.configured,
                ),
        ),
        if (slot.slotState == PrimaryTenantSlotState.configured) ...[
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'Configured draft is ready to send.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ],
      ],
    );
  }

  Widget _summaryForConfigured(PrimaryTenantSlot slot) {
    if (slot.slotState != PrimaryTenantSlotState.configured &&
        slot.slotState != PrimaryTenantSlotState.vacant &&
        slot.slotState != PrimaryTenantSlotState.slotOpen) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Draft summary',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.sm),
          _SummaryLine(
            label: 'Tenant email',
            value: slot.recipientEmail ?? '-',
          ),
          _SummaryLine(
            label: 'Start date',
            value: slot.occupancyStartDate ?? '-',
          ),
          _SummaryLine(
            label: 'Term type',
            value: _labelForTermType(slot.termType ?? _termType),
          ),
          if (slot.occupancyEndDate != null)
            _SummaryLine(label: 'End date', value: slot.occupancyEndDate!),
          if (slot.draftNotes != null && slot.draftNotes!.isNotEmpty)
            _SummaryLine(label: 'Notes', value: slot.draftNotes!),
          _SummaryLine(
            label: 'Permissions',
            value: slot.draftPermissions.isEmpty
                ? 'Default permissions'
                : '${slot.draftPermissions.length} toggles',
          ),
        ],
      ),
    );
  }

  Widget _invitationPendingView(PrimaryTenantSlot slot) {
    final invite = slot.activeInvitation;
    if (invite == null) {
      return const _InfoBanner(
        title: 'Invitation pending',
        message: 'The invitation is being prepared.',
      );
    }

    final shareValue = invite.inviteUrl ?? invite.plainToken ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _InfoBanner(
          title: 'Invitation pending',
          message: 'Share the link or QR code below.',
        ),
        const SizedBox(height: AppSpacing.md),
        HouseholdInviteShareCard(inviteUrl: shareValue),
        const SizedBox(height: AppSpacing.md),
        AppButton(
          label: 'Resend invitation',
          variant: AppButtonVariant.secondary,
          isLoading: _submitting,
          onPressed: _submitting ? null : _resendInvitation,
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          label: 'Cancel invitation',
          variant: AppButtonVariant.danger,
          isLoading: _submitting,
          onPressed: _submitting ? null : _cancelInvitation,
        ),
      ],
    );
  }

  Widget _occupiedView(PrimaryTenantSlot slot) {
    final occupancy = slot.currentOccupancy;
    if (occupancy == null) {
      return const _InfoBanner(
        title: 'Occupied',
        message: 'Primary tenant is active.',
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Current resident',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
              OccupancyLifecycleBadge(
                lifecycleStatus: occupancy.lifecycleStatus,
                isOperational: occupancy.isOperational,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          _SummaryLine(
            label: 'Lifecycle',
            value: _labelForLifecycle(occupancy.lifecycleStatus),
          ),
          _SummaryLine(
            label: 'Status',
            value: occupancyLifecycleHeadline(
              lifecycleStatus: occupancy.lifecycleStatus,
              isOperational: occupancy.isOperational,
              startDate: occupancy.startDate ?? slot.occupancyStartDate,
            ),
          ),
          _SummaryLine(
            label: 'Start date',
            value: occupancy.startDate ?? slot.occupancyStartDate ?? '-',
          ),
          if (occupancy.endDate != null)
            _SummaryLine(label: 'End date', value: occupancy.endDate!),
          if (occupancy.occupancyExpiringInDays != null)
            _SummaryLine(
              label: 'Expiry',
              value: '${occupancy.occupancyExpiringInDays} days',
            ),
          if (occupancy.residentRole != null)
            _SummaryLine(label: 'Role', value: occupancy.residentRole!),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final slotAsync = ref.watch(primaryTenantSlotProvider(widget.unitId));
    final slot = slotAsync.valueOrNull;

    if (slot != null && slot.updatedAt != _loadedSnapshot && !_isDirty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() => _applySlotDraft(slot));
      });
    }

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Invite resident'),
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: _submitting ? null : () => context.pop(),
          child: const Icon(CupertinoIcons.back),
        ),
      ),
      child: SafeArea(
        child: slotAsync.when(
          loading: () => const LoadingIndicator(
            variant: LoadingVariant.skeletonList,
            skeletonRows: 5,
          ),
          error: (error, _) => ErrorState(
            message: error.toString(),
            onRetry: () =>
                ref.invalidate(primaryTenantSlotProvider(widget.unitId)),
          ),
          data: (slot) {
            final isEditable =
                slot.canEditDraft &&
                !slot.isInvitationPending &&
                !slot.hasOperationalPrimaryOccupancy;

            return ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                _stateBanner(slot),
                const SizedBox(height: AppSpacing.md),
                if (isEditable) _draftEditor(slot),
                if (slot.slotState == PrimaryTenantSlotState.configured) ...[
                  const SizedBox(height: AppSpacing.lg),
                  _summaryForConfigured(slot),
                ],
                if (slot.isInvitationPending) ...[
                  const SizedBox(height: AppSpacing.lg),
                  _invitationPendingView(slot),
                ],
                if (slot.isOccupied || slot.isMovingOut) ...[
                  const SizedBox(height: AppSpacing.lg),
                  _occupiedView(slot),
                ],
                if (_error != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    _error!,
                    style: const TextStyle(color: CupertinoColors.systemRed),
                  ),
                  if (_error == tenantReplacementInviteMessage) ...[
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: CupertinoButton(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: AppSpacing.sm,
                            ),
                            color: CupertinoColors.systemGrey5,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            onPressed: _editStartDate,
                            child: const Text('Change lease start date'),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: CupertinoButton(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: AppSpacing.sm,
                            ),
                            color: CupertinoColors.systemGrey5,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            onPressed: _showManagerHelpDialog,
                            child: const Text('Contact building manager'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            message,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.label.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.sm),
        CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: onTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 14,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.border),
              boxShadow: AppShadows.sm,
            ),
            child: Text(
              value,
              style: AppTypography.body.copyWith(color: AppColors.textPrimary),
            ),
          ),
        ),
      ],
    );
  }
}

class _TermTypeSelector extends StatelessWidget {
  const _TermTypeSelector({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  String _labelFor(String key) {
    return switch (key) {
      'fixed_term' => 'Fixed term',
      'month_to_month' => 'Month-to-month',
      'permanent' => 'Permanent',
      _ => key,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Term type',
          style: AppTypography.label.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.sm),
        CupertinoSlidingSegmentedControl<String>(
          groupValue: value,
          children: {
            for (final term in primaryTenantTermTypeValues)
              term: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                child: Text(_labelFor(term)),
              ),
          },
          onValueChanged: (selected) {
            if (selected != null) onChanged(selected);
          },
        ),
      ],
    );
  }
}

class _PermissionList extends StatelessWidget {
  const _PermissionList({required this.values, required this.onChanged});

  final Map<String, bool> values;
  final void Function(String key, bool value) onChanged;

  String _labelFor(String key) {
    final spec = _primaryTenantPermissionSpecs
        .where((s) => s.key == key)
        .firstOrNull;
    if (spec != null) return spec.label;
    return key.replaceAll('.', ' ').replaceAll('_', ' ');
  }

  @override
  Widget build(BuildContext context) {
    final keys = <String>{
      ..._primaryTenantPermissionSpecs.map((e) => e.key),
      ...values.keys,
    }.toList();

    return Column(
      children: [
        for (final key in keys)
          Container(
            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _labelFor(key),
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
                CupertinoSwitch(
                  value: values[key] ?? true,
                  onChanged: (value) => onChanged(key, value),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _PrimaryTenantPermissionSpec {
  const _PrimaryTenantPermissionSpec({required this.key, required this.label});

  final String key;
  final String label;
}
