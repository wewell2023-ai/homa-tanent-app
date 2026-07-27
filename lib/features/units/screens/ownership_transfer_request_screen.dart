import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/api_resilience.dart';
import '../../../core/operational_feedback.dart';
import '../../../core/theme.dart';
import '../../../design_system/design_system.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../services/household_service.dart';
import '../models/ownership_transfer_request.dart';
import '../providers/household_providers.dart';
import '../services/ownership_transfer_service.dart';

class OwnershipTransferRequestScreen extends ConsumerStatefulWidget {
  const OwnershipTransferRequestScreen({
    super.key,
    required this.unitId,
    this.initialNewOwnerUserId,
    this.initialNewOwnerEmail,
    this.initialNewOwnerName,
  });

  final String unitId;
  final String? initialNewOwnerUserId;
  final String? initialNewOwnerEmail;
  final String? initialNewOwnerName;

  @override
  ConsumerState<OwnershipTransferRequestScreen> createState() =>
      _OwnershipTransferRequestScreenState();
}

class _OwnershipTransferRequestScreenState
    extends ConsumerState<OwnershipTransferRequestScreen> {
  final _notesController = TextEditingController();
  final _picker = ImagePicker();

  String? _selectedOwnerUserId;
  String? _selectedOwnerEmail;
  String? _selectedOwnerName;
  DateTime? _effectiveDate;
  String? _generalError;
  String? _ownerError;
  String? _dateError;
  String? _proofError;
  bool _submitting = false;
  bool _uploadingProof = false;
  List<String> _documentIds = const [];
  String? _proofLabel;

  @override
  void initState() {
    super.initState();
    _selectedOwnerUserId = widget.initialNewOwnerUserId;
    _selectedOwnerEmail = widget.initialNewOwnerEmail;
    _selectedOwnerName = widget.initialNewOwnerName;
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  OwnershipTransferRequest? get _currentRequest =>
      ref.watch(ownershipTransferRequestStateProvider(widget.unitId));

  Future<void> _pickOwner(List<HouseholdMember> members) async {
    final chosen = await showCupertinoModalPopup<HouseholdMember?>(
      context: context,
      builder: (context) => _OwnerPickerSheet(
        members: members,
        selectedUserId: _selectedOwnerUserId,
      ),
    );

    if (!mounted || chosen == null) return;
    setState(() {
      _selectedOwnerUserId = chosen.userId;
      _selectedOwnerEmail = chosen.userEmail;
      _selectedOwnerName = chosen.userName;
      _ownerError = null;
      _generalError = null;
    });
  }

  Future<DateTime?> _pickDate(DateTime initialDate) async {
    return showCupertinoModalPopup<DateTime>(
      context: context,
      builder: (context) {
        var selected = initialDate;
        return Container(
          height: 360,
          decoration: const BoxDecoration(
            color: CupertinoColors.systemBackground,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            top: false,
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
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Cancel'),
                      ),
                      const Spacer(),
                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        onPressed: () => Navigator.of(context).pop(selected),
                        child: const Text('Done'),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.date,
                    initialDateTime: initialDate,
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
        );
      },
    );
  }

  Future<void> _pickEffectiveDate() async {
    FocusScope.of(context).unfocus();
    final picked = await _pickDate(_effectiveDate ?? DateTime.now());
    if (!mounted || picked == null) return;
    setState(() {
      _effectiveDate = picked;
      _dateError = null;
      _generalError = null;
    });
  }

  Future<void> _attachProof() async {
    final source = await showCupertinoModalPopup<ImageSource?>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('Add proof'),
        message: const Text(
          'Upload an ownership or sale document for the manager to review.',
        ),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(context).pop(ImageSource.gallery),
            child: const Text('Choose from gallery'),
          ),
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(context).pop(ImageSource.camera),
            child: const Text('Take a photo'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ),
    );

    if (!mounted || source == null) return;

    final file = await _picker.pickImage(
      source: source,
      imageQuality: 92,
    );
    if (!mounted || file == null) return;

    setState(() {
      _uploadingProof = true;
      _proofError = null;
    });

    try {
      final documentId = await ref
          .read(ownershipTransferServiceProvider)
          .uploadProofDocument(file);
      if (!mounted) return;
      setState(() {
        _documentIds = [documentId];
        _proofLabel = file.name;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        final apiError = apiErrorFrom(error);
        _proofError = apiError.message;
      });
    } finally {
      if (mounted) {
        setState(() => _uploadingProof = false);
      }
    }
  }

  void _clearProof() {
    setState(() {
      _documentIds = const [];
      _proofLabel = null;
      _proofError = null;
    });
  }

  Future<void> _submit(List<HouseholdMember> members) async {
    final ownerId = _selectedOwnerUserId;
    final effectiveDate = _effectiveDate;
    final owner = _resolveSelectedOwner(members);

    setState(() {
      _ownerError = ownerId == null ? 'New owner email is required.' : null;
      _dateError = effectiveDate == null ? 'Effective transfer date is required.' : null;
      _generalError = null;
    });

    if (ownerId == null || effectiveDate == null || _submitting) {
      return;
    }

    setState(() => _submitting = true);
    try {
      final request = await ref.read(ownershipTransferServiceProvider).createRequest(
            unitId: widget.unitId,
            newOwnerUserId: ownerId,
            effectiveDate: effectiveDate,
            notes: _notesController.text.trim().isEmpty
                ? null
                : _notesController.text.trim(),
            documentIds: _documentIds,
          );

      if (!mounted) return;

      final enriched = request.copyWith(
        requestedOwnerEmail: owner?.userEmail ?? _selectedOwnerEmail,
        requestedOwnerName: owner?.userName ?? _selectedOwnerName,
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
        submittedAt: DateTime.now(),
      );

      ref.read(ownershipTransferRequestStateProvider(widget.unitId).notifier).state =
          enriched;
      OperationalFeedback.success(
        ref,
        'Ownership transfer request submitted',
      );
    } catch (error) {
      if (!mounted) return;
      final apiError = apiErrorFrom(error);
      setState(() {
        _generalError = apiError.message;
        _ownerError = apiError.fieldErrors['new_owner_user_id']?.first;
        _dateError = apiError.fieldErrors['effective_date']?.first;
        _proofError = apiError.fieldErrors['document_ids']?.first;
      });
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _cancelRequest(OwnershipTransferRequest request) async {
    setState(() => _submitting = true);
    try {
      await ref.read(ownershipTransferServiceProvider).cancelRequest(request.id);
      if (!mounted) return;
      ref.read(ownershipTransferRequestStateProvider(widget.unitId).notifier).state =
          null;
      OperationalFeedback.success(ref, 'Ownership transfer request cancelled');
      if (mounted && context.canPop()) {
        context.pop(true);
      }
    } catch (error) {
      if (!mounted) return;
      final apiError = apiErrorFrom(error);
      setState(() => _generalError = apiError.message);
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  HouseholdMember? _resolveSelectedOwner(List<HouseholdMember> members) {
    final selectedId = _selectedOwnerUserId;
    if (selectedId == null) return null;
    for (final member in members) {
      if (member.userId == selectedId) return member;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final request = _currentRequest;
    final membersAsync = ref.watch(householdMembersProvider(widget.unitId));
    final unitAsync = ref.watch(unitOverviewProvider(widget.unitId));
    final unit = unitAsync.valueOrNull ?? const <String, dynamic>{};
    final members = membersAsync.valueOrNull ?? const <HouseholdMember>[];
    final eligibleMembers = members
        .where((member) => (member.userEmail?.trim().isNotEmpty ?? false))
        .toList(growable: false);
    final unitNumber =
        unit['unit_number']?.toString() ?? widget.unitId;

    final selectedOwner = _resolveSelectedOwner(eligibleMembers);
    final displayOwnerEmail =
        selectedOwner?.userEmail ?? _selectedOwnerEmail ?? '';
    final displayOwnerName =
        selectedOwner?.userName ?? _selectedOwnerName ?? '';

    final isReadOnly = request?.isPending == true;

    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGrey6,
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Ownership Transfer'),
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => context.pop(),
          child: const Icon(CupertinoIcons.back),
        ),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          children: [
            _HeaderCard(
              unitLabel: unitNumber,
              isReadOnly: isReadOnly,
            ),
            const SizedBox(height: AppSpacing.lg),
            if (isReadOnly && request != null) ...[
              _SubmittedStatusCard(request: request),
              const SizedBox(height: AppSpacing.lg),
              _ReadOnlyDetailsCard(request: request),
              const SizedBox(height: AppSpacing.lg),
              if ((request.notes ?? '').trim().isNotEmpty)
                _ReadOnlyNotesCard(notes: request.notes!.trim()),
              if ((request.notes ?? '').trim().isNotEmpty)
                const SizedBox(height: AppSpacing.lg),
              if (request.documentIds.isNotEmpty) ...[
                _ReadOnlyProofCard(
                  documentCount: request.documentIds.length,
                  documentIds: request.documentIds,
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
              if (_generalError != null) ...[
                _ErrorBanner(message: _generalError!),
                const SizedBox(height: AppSpacing.lg),
              ],
              AppButton(
                label: _submitting ? 'Cancelling…' : 'Cancel Request',
                variant: AppButtonVariant.danger,
                isLoading: _submitting,
                onPressed: _submitting ? null : () => _cancelRequest(request),
              ),
            ] else ...[
              _InfoBanner(
                title: 'This request will be reviewed by the building manager before ownership is transferred.',
                icon: CupertinoIcons.info_circle_fill,
              ),
              const SizedBox(height: AppSpacing.lg),
              _OwnerSelectorCard(
                label: 'New owner email',
                value: displayOwnerEmail,
                secondaryValue: displayOwnerName.isEmpty ? null : displayOwnerName,
                isLoading: membersAsync.isLoading && !membersAsync.hasValue,
                errorText: _ownerError,
                onTap: eligibleMembers.isEmpty
                    ? null
                    : () => _pickOwner(eligibleMembers),
              ),
              const SizedBox(height: AppSpacing.lg),
              _DateSelectorCard(
                label: 'Effective transfer date',
                value: _effectiveDate == null
                    ? null
                    : _formatDate(_effectiveDate!),
                errorText: _dateError,
                onTap: _pickEffectiveDate,
              ),
              const SizedBox(height: AppSpacing.lg),
              _NotesField(
                controller: _notesController,
                label: 'Notes',
                placeholder: 'Add any context for the manager (optional)',
              ),
              const SizedBox(height: AppSpacing.lg),
              _ProofUploadCard(
                proofLabel: _proofLabel,
                errorText: _proofError,
                uploading: _uploadingProof,
                onAttach: _attachProof,
                onRemove: _documentIds.isEmpty ? null : _clearProof,
              ),
              if (_generalError != null) ...[
                const SizedBox(height: AppSpacing.lg),
                _ErrorBanner(message: _generalError!),
              ],
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Cancel',
                      variant: AppButtonVariant.secondary,
                      onPressed: () => context.pop(),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: AppButton(
                      label: _submitting ? 'Submitting…' : 'Submit Request',
                      isLoading: _submitting,
                      onPressed: _selectedOwnerUserId != null &&
                              _effectiveDate != null &&
                              !_submitting
                          ? () => _submit(eligibleMembers)
                          : null,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

String _formatDate(DateTime value) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[value.month - 1]} ${value.day}, ${value.year}';
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({
    required this.unitLabel,
    required this.isReadOnly,
  });

  final String unitLabel;
  final bool isReadOnly;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Icon(
              CupertinoIcons.arrow_right_arrow_left,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ownership Transfer',
                  style: AppTypography.title.copyWith(fontSize: 18),
                ),
                const SizedBox(height: 4),
                Text(
                  'Unit $unitLabel',
                  style: AppTypography.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (isReadOnly)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'Read only',
                style: AppTypography.label.copyWith(
                  color: AppColors.accent,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({
    required this.title,
    required this.icon,
  });

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              title,
              style: AppTypography.body.copyWith(
                color: AppColors.textPrimary,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OwnerSelectorCard extends StatelessWidget {
  const _OwnerSelectorCard({
    required this.label,
    required this.value,
    required this.isLoading,
    required this.onTap,
    this.secondaryValue,
    this.errorText,
  });

  final String label;
  final String value;
  final String? secondaryValue;
  final bool isLoading;
  final String? errorText;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return _SelectableCard(
      label: label,
      value: value.isEmpty ? 'Select owner email' : value,
      secondaryValue: secondaryValue,
      hint: 'The transfer is linked to a user account.',
      errorText: errorText,
      isLoading: isLoading,
      onTap: onTap,
    );
  }
}

class _DateSelectorCard extends StatelessWidget {
  const _DateSelectorCard({
    required this.label,
    required this.value,
    required this.onTap,
    this.errorText,
  });

  final String label;
  final String? value;
  final String? errorText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _SelectableCard(
      label: label,
      value: value ?? 'Select date',
      hint: 'Ownership transfer takes effect on this date.',
      errorText: errorText,
      onTap: onTap,
    );
  }
}

class _SelectableCard extends StatelessWidget {
  const _SelectableCard({
    required this.label,
    required this.value,
    required this.hint,
    required this.onTap,
    this.secondaryValue,
    this.errorText,
    this.isLoading = false,
  });

  final String label;
  final String value;
  final String hint;
  final String? secondaryValue;
  final String? errorText;
  final bool isLoading;
  final VoidCallback? onTap;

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
        GestureDetector(
          onTap: onTap,
          child: AppCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (isLoading)
                        const CupertinoActivityIndicator()
                      else
                        Text(
                          value,
                          style: AppTypography.title.copyWith(fontSize: 16),
                        ),
                      if (secondaryValue != null &&
                          secondaryValue!.trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          secondaryValue!,
                          style: AppTypography.body.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 4),
                      Text(
                        hint,
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Icon(
                  CupertinoIcons.chevron_down,
                  size: 18,
                  color: onTap == null
                      ? AppColors.textSecondary.withValues(alpha: 0.4)
                      : AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            errorText!,
            style: AppTypography.bodySm.copyWith(color: AppColors.danger),
          ),
        ],
      ],
    );
  }
}

class _NotesField extends StatelessWidget {
  const _NotesField({
    required this.controller,
    required this.label,
    required this.placeholder,
  });

  final TextEditingController controller;
  final String label;
  final String placeholder;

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
        CupertinoTextField(
          controller: controller,
          placeholder: placeholder,
          minLines: 4,
          maxLines: 6,
          textInputAction: TextInputAction.newline,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          style: AppTypography.body.copyWith(color: AppColors.textPrimary),
          placeholderStyle: AppTypography.body.copyWith(
            color: AppColors.textSecondary.withValues(alpha: 0.7),
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.border),
            boxShadow: AppShadows.sm,
          ),
        ),
      ],
    );
  }
}

class _ProofUploadCard extends StatelessWidget {
  const _ProofUploadCard({
    required this.proofLabel,
    required this.errorText,
    required this.uploading,
    required this.onAttach,
    required this.onRemove,
  });

  final String? proofLabel;
  final String? errorText;
  final bool uploading;
  final VoidCallback onAttach;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Proof of ownership or sale',
          style: AppTypography.label.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                proofLabel == null ? 'No proof attached' : proofLabel!,
                style: AppTypography.body.copyWith(
                  color: proofLabel == null
                      ? AppColors.textSecondary
                      : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Optional. Upload a sale agreement, deed, or ownership document.',
                style: AppTypography.bodySm.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: uploading ? 'Uploading…' : 'Upload proof',
                      isLoading: uploading,
                      onPressed: uploading ? null : onAttach,
                      variant: AppButtonVariant.secondary,
                    ),
                  ),
                  if (onRemove != null) ...[
                    const SizedBox(width: AppSpacing.sm),
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: onRemove,
                      child: const Text('Remove'),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            errorText!,
            style: AppTypography.bodySm.copyWith(color: AppColors.danger),
          ),
        ],
      ],
    );
  }
}

class _SubmittedStatusCard extends StatelessWidget {
  const _SubmittedStatusCard({required this.request});

  final OwnershipTransferRequest request;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Icon(
              CupertinoIcons.check_mark_circled_solid,
              color: AppColors.accent,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ownership Transfer Request Submitted',
                  style: AppTypography.title.copyWith(fontSize: 17),
                ),
                const SizedBox(height: 4),
                Text(
                  'Status: ${request.statusLabel}',
                  style: AppTypography.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReadOnlyDetailsCard extends StatelessWidget {
  const _ReadOnlyDetailsCard({required this.request});

  final OwnershipTransferRequest request;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ReadOnlyRow(label: 'Requested owner', value: request.requestedOwnerLabel),
          const SizedBox(height: AppSpacing.sm),
          _ReadOnlyRow(
            label: 'Effective transfer date',
            value: request.effectiveDateLabel,
          ),
          const SizedBox(height: AppSpacing.sm),
          _ReadOnlyRow(label: 'Current status', value: request.statusLabel),
          const SizedBox(height: AppSpacing.sm),
          _ReadOnlyRow(
            label: 'Submitted date',
            value: request.submittedDateLabel,
          ),
        ],
      ),
    );
  }
}

class _ReadOnlyNotesCard extends StatelessWidget {
  const _ReadOnlyNotesCard({required this.notes});

  final String notes;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Notes',
            style: AppTypography.label.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            notes,
            style: AppTypography.body.copyWith(color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }
}

class _ReadOnlyProofCard extends StatelessWidget {
  const _ReadOnlyProofCard({
    required this.documentCount,
    required this.documentIds,
  });

  final int documentCount;
  final List<String> documentIds;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Proof uploaded',
            style: AppTypography.label.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '$documentCount document${documentCount == 1 ? '' : 's'} attached',
            style: AppTypography.body.copyWith(color: AppColors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final id in documentIds) ...[
            Text(
              id,
              style: AppTypography.bodySm.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReadOnlyRow extends StatelessWidget {
  const _ReadOnlyRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTypography.bodySm.copyWith(color: AppColors.textSecondary),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: AppTypography.body.copyWith(color: AppColors.textPrimary),
          ),
        ),
      ],
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(CupertinoIcons.exclamationmark_triangle_fill,
              color: AppColors.danger),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: AppTypography.body.copyWith(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
  }
}

class _OwnerPickerSheet extends StatefulWidget {
  const _OwnerPickerSheet({
    required this.members,
    required this.selectedUserId,
  });

  final List<HouseholdMember> members;
  final String? selectedUserId;

  @override
  State<_OwnerPickerSheet> createState() => _OwnerPickerSheetState();
}

class _OwnerPickerSheetState extends State<_OwnerPickerSheet> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<HouseholdMember> get _filteredMembers {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return widget.members;
    return widget.members.where((member) {
      final name = (member.userName ?? '').toLowerCase();
      final email = (member.userEmail ?? '').toLowerCase();
      return name.contains(query) || email.contains(query);
    }).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final members = _filteredMembers;
    return SafeArea(
      top: false,
      child: Container(
        height: 560,
        decoration: const BoxDecoration(
          color: CupertinoColors.systemGroupedBackground,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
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
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const Spacer(),
                  const Text(
                    'Select owner',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                  const Spacer(),
                  const SizedBox(width: 64),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              child: CupertinoSearchTextField(
                controller: _searchController,
                placeholder: 'Search by name or email',
                onChanged: (_) => setState(() {}),
              ),
            ),
            Expanded(
              child: members.isEmpty
                  ? const Center(
                      child: Text('No eligible owner emails found.'),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.sm,
                        AppSpacing.md,
                        AppSpacing.md,
                      ),
                      itemBuilder: (context, index) {
                        final member = members[index];
                        final selected =
                            member.userId == widget.selectedUserId;
                        return GestureDetector(
                          onTap: () => Navigator.of(context).pop(member),
                          child: AppCard(
                            child: Row(
                              children: [
                                Container(
                                    width: 42,
                                    height: 42,
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(
                                      alpha: 0.12,
                                    ),
                                    borderRadius:
                                        BorderRadius.circular(AppRadius.md),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    _initialLetter(member),
                                    style: AppTypography.title.copyWith(
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        member.userName?.trim().isNotEmpty ==
                                                true
                                            ? member.userName!.trim()
                                            : 'Owner candidate',
                                        style: AppTypography.title.copyWith(
                                          fontSize: 16,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        member.userEmail ?? '',
                                        style: AppTypography.body.copyWith(
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (selected)
                                  const Icon(
                                    CupertinoIcons.check_mark_circled_solid,
                                    color: AppColors.accent,
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemCount: members.length,
                    ),
            ),
          ],
        ),
      ),
    );
  }

  String _initialLetter(HouseholdMember member) {
    final source = (member.userName ?? member.userEmail ?? '?').trim();
    if (source.isEmpty) return '?';
    return source[0].toUpperCase();
  }
}
