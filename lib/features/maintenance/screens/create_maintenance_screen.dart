import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/active_building_provider.dart';
import '../../../core/debug/trace_401.dart';
import '../../../core/debug/auth_debug.dart';
import '../../../services/api/dio_provider.dart';
import '../../../design_system/design_system.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_text_field.dart';
import '../../../widgets/operational_bottom_sheet.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/utils/active_context.dart';
import '../../onboarding/models/resident_session.dart';
import '../models/maintenance_request.dart';
import '../providers/maintenance_provider.dart';
import '../services/maintenance_service.dart';

const _categories = [
  'plumbing',
  'electrical',
  'hvac',
  'cleaning',
  'appliance',
  'noise',
  'security',
  'common_area',
  'other',
];

const _priorities = ['low', 'normal', 'high', 'urgent', 'emergency'];

const _maxPhotos = 5;
const _facebookBlue = Color(0xFF1877F2);

const _scopeOptions = [
  _ScopeOption(icon: FontAwesomeIcons.house, label: 'My Unit', scope: 'unit'),
  _ScopeOption(
    icon: FontAwesomeIcons.building,
    label: 'Building / Common Area',
    scope: 'building',
  ),
  _ScopeOption(
    icon: FontAwesomeIcons.screwdriverWrench,
    label: 'Equipment',
    scope: 'asset',
  ),
  _ScopeOption(icon: FontAwesomeIcons.star, label: 'Amenity', scope: 'amenity'),
  _ScopeOption(
    icon: FontAwesomeIcons.squareParking,
    label: 'Parking',
    scope: 'parking',
  ),
  _ScopeOption(
    icon: FontAwesomeIcons.boxOpen,
    label: 'Storage',
    scope: 'storage',
  ),
  _ScopeOption(
    icon: FontAwesomeIcons.circleQuestion,
    label: 'Other',
    scope: 'other',
  ),
];

class _SelectedPhoto {
  const _SelectedPhoto({required this.file});

  final XFile file;
}

class _ScopeOption {
  const _ScopeOption({
    required this.icon,
    required this.label,
    required this.scope,
  });

  final IconData icon;
  final String label;
  final String scope;
}

class CreateMaintenanceScreen extends ConsumerStatefulWidget {
  const CreateMaintenanceScreen({super.key});

  @override
  ConsumerState<CreateMaintenanceScreen> createState() =>
      _CreateMaintenanceScreenState();
}

class _CreateMaintenanceScreenState
    extends ConsumerState<CreateMaintenanceScreen> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _picker = ImagePicker();

  var _scope = 'unit';
  var _category = _categories.first;
  var _priority = 'normal';
  var _isSubmitting = false;
  String? _error;
  MaintenanceRequestAsset? _selectedAsset;
  final List<_SelectedPhoto> _photos = [];

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String _formatCategory(String value) {
    return value
        .split('_')
        .map(
          (part) => part.isEmpty
              ? part
              : '${part[0].toUpperCase()}${part.substring(1)}',
        )
        .join(' ');
  }

  Future<void> _showPhotoOptions() async {
    if (_photos.length >= _maxPhotos) {
      setState(() => _error = 'You can attach up to $_maxPhotos photos.');
      return;
    }

    await showOperationalActionSheet(
      context: context,
      title: 'Add photo',
      message: 'Take a new photo or choose one from your library.',
      actions: [
        OperationalSheetAction(
          label: 'Take photo',
          onPressed: () => _pickPhoto(ImageSource.camera),
        ),
        OperationalSheetAction(
          label: 'Upload photo',
          onPressed: () => _pickPhoto(ImageSource.gallery),
        ),
      ],
    );
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 85,
      );
      if (file == null || !mounted) return;

      setState(() {
        _error = null;
        _photos.add(_SelectedPhoto(file: file));
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Could not access the camera or photo library.');
    }
  }

  void _removePhoto(int index) {
    setState(() => _photos.removeAt(index));
  }

  Future<void> _submit() async {
    final title = _titleController.text.trim();
    final description = _descriptionController.text.trim();
    final session = ref.read(authProvider).resident;
    final activeBuildingId = ref.read(activeBuildingIdProvider);
    final selectedBuildingId =
        activeBuildingId ??
        _primaryOccupancy(session)?.buildingId ??
        session?.residentBuildings.firstOrNull?.id;
    final selectedUnitId = _currentUnitForBuilding(
      session,
      selectedBuildingId,
    )?.unitId;

    if (title.isEmpty || description.isEmpty) {
      setState(() => _error = 'Title and description are required.');
      return;
    }

    if (selectedBuildingId == null || selectedBuildingId.isEmpty) {
      setState(
        () => _error =
            'No active building found. Please select a building and try again.',
      );
      return;
    }

    if (_scope == 'unit' &&
        (selectedUnitId == null || selectedUnitId.isEmpty)) {
      setState(() => _error = 'No active unit found for this building.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      final service = ref.read(maintenanceServiceProvider);
      final existingIds =
          (ref.read(myMaintenanceRequestsProvider).valueOrNull ?? const [])
              .map((request) => request.id)
              .toSet();
      final attachments = <Map<String, dynamic>>[];

      for (final photo in _photos) {
        final uploaded = await service.uploadAttachment(photo.file);
        attachments.add({
          if (uploaded['document_id'] != null)
            'document_id': uploaded['document_id'],
          'file_type': uploaded['file_type'],
          // kept for backward compatibility if server returns it; backend accepts nullable file_url
          'file_url': uploaded['file_url'],
        });
      }

      final created = await service.create(
        request: MaintenanceRequestCreateModel(
          buildingId: selectedBuildingId,
          scope: _scope,
          unitId: _scope == 'unit' ? selectedUnitId : null,
          assetId: _scope == 'asset' ? _selectedAsset?.id : null,
          category: _category,
          priority: _priority,
          title: title,
          description: description,
          attachments: attachments.isEmpty ? null : attachments,
        ),
      );
      ref.invalidate(myMaintenanceRequestsProvider);
      if (!mounted) return;
      final isDuplicateFollow =
          _scope == 'asset' && existingIds.contains(created.id);
      if (isDuplicateFollow) {
        await showCupertinoDialog<void>(
          context: context,
          builder: (context) => CupertinoAlertDialog(
            title: const Text('Already reported'),
            content: const Text(
              'This issue has already been reported.\nYou are now following updates.',
            ),
            actions: [
              CupertinoDialogAction(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
        );
        if (!mounted) return;
        context.pop();
        context.push('/maintenance/${created.id}');
      } else {
        context.pop();
      }
    } on DioException catch (e, stackTrace) {
      logDioException(e, stackTrace);
      log401Trace('CreateMaintenanceScreen._submit', e, stackTrace: stackTrace);
      setState(() => _error = mapDioException(e).message);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<MaintenanceRequestAsset?> _showAssetPicker(String buildingId) {
    return showCupertinoModalPopup<MaintenanceRequestAsset>(
      context: context,
      builder: (context) {
        return _AssetPickerSheet(
          buildingId: buildingId,
          service: ref.read(maintenanceServiceProvider),
          selectedAsset: _selectedAsset,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authProvider).resident;
    final activeBuildingId = ref.watch(activeBuildingIdProvider);
    final selectedBuildingId =
        activeBuildingId ??
        _primaryOccupancy(session)?.buildingId ??
        session?.residentBuildings.firstOrNull?.id;
    final selectedUnit = _currentUnitForBuilding(session, selectedBuildingId);
    final selectedAsset = _selectedAsset;

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('New request')),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Text(
              'Where is the issue?',
              style: AppTypography.label.copyWith(color: AppColors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.sm),
            ..._scopeOptions.map((option) {
              final selected = option.scope == _scope;
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: _ScopeCard(
                  option: option,
                  selected: selected,
                  onTap: () {
                    setState(() {
                      _scope = option.scope;
                      _error = null;
                      if (_scope != 'asset') {
                        _selectedAsset = null;
                      }
                    });
                  },
                ),
              );
            }),
            if (_scope == 'unit') ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                selectedUnit?.unitNumber != null
                    ? 'Using unit ${selectedUnit!.unitNumber} automatically.'
                    : 'Using your active unit automatically.',
                style: AppTypography.bodySm.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            if (_scope == 'asset') ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                'Select equipment (optional)',
                style: AppTypography.label.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (selectedAsset == null)
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: selectedBuildingId == null
                      ? null
                      : () async {
                          final picked = await _showAssetPicker(
                            selectedBuildingId,
                          );
                          if (!mounted || picked == null) return;
                          setState(() {
                            _selectedAsset = picked;
                            _error = null;
                          });
                        },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const FaIcon(
                          FontAwesomeIcons.screwdriverWrench,
                          size: 16,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Select equipment',
                            style: AppTypography.body.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const Icon(
                          CupertinoIcons.chevron_down,
                          size: 16,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: _facebookBlue.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: _facebookBlue),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: FaIcon(
                          FontAwesomeIcons.screwdriverWrench,
                          size: 16,
                          color: _facebookBlue,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              selectedAsset.name,
                              style: AppTypography.body.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              selectedAsset.assetCode?.isNotEmpty == true
                                  ? selectedAsset.assetCode!
                                  : (selectedAsset.location?.isNotEmpty == true
                                        ? selectedAsset.location!
                                        : 'Equipment selected'),
                              style: AppTypography.bodySm.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            CupertinoButton(
                              padding: EdgeInsets.zero,
                              minimumSize: Size.zero,
                              onPressed: () async {
                                if (selectedBuildingId == null) return;
                                final picked = await _showAssetPicker(
                                  selectedBuildingId,
                                );
                                if (!mounted || picked == null) return;
                                setState(() {
                                  _selectedAsset = picked;
                                  _error = null;
                                });
                              },
                              child: Text(
                                'Change',
                                style: AppTypography.bodySm.copyWith(
                                  color: _facebookBlue,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              controller: _titleController,
              label: 'Title',
              placeholder: 'Leaking faucet',
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: AppSpacing.md),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Description',
                  style: AppTypography.label.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                CupertinoTextField(
                  controller: _descriptionController,
                  placeholder: 'Describe the issue…',
                  minLines: 4,
                  maxLines: 6,
                  textInputAction: TextInputAction.newline,
                  keyboardType: TextInputType.multiline,
                  style: AppTypography.body.copyWith(
                    color: AppColors.textPrimary,
                  ),
                  placeholderStyle: AppTypography.body.copyWith(
                    color: AppColors.textSecondary.withValues(alpha: 0.7),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.md,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: AppColors.border),
                    boxShadow: AppShadows.sm,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Category',
              style: AppTypography.label.copyWith(color: AppColors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final category in _categories)
                  _CategoryChip(
                    label: _formatCategory(category),
                    selected: _category == category,
                    onTap: () => setState(() => _category = category),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Priority',
              style: AppTypography.label.copyWith(color: AppColors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.sm),
            CupertinoSlidingSegmentedControl<String>(
              groupValue: _priority,
              children: {
                for (final priority in _priorities)
                  priority: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 6,
                    ),
                    child: Text(priority, style: const TextStyle(fontSize: 11)),
                  ),
              },
              onValueChanged: (value) {
                if (value != null) setState(() => _priority = value);
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Photos',
                    style: AppTypography.label.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: _isSubmitting ? null : _showPhotoOptions,
                  child: const Text('Add photo'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (_photos.isEmpty)
              Text(
                'Add photos to help maintenance understand the issue.',
                style: AppTypography.bodySm.copyWith(
                  color: AppColors.textSecondary,
                ),
              )
            else
              SizedBox(
                height: 96,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _photos.length,
                  separatorBuilder: (_, index) =>
                      const SizedBox(width: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final photo = _photos[index];
                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          child: Image.file(
                            File(photo.file.path),
                            width: 96,
                            height: 96,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          top: -6,
                          right: -6,
                          child: CupertinoButton(
                            padding: EdgeInsets.zero,
                            minimumSize: Size.zero,
                            onPressed: _isSubmitting
                                ? null
                                : () => _removePhoto(index),
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.border),
                              ),
                              padding: const EdgeInsets.all(4),
                              child: const Icon(
                                CupertinoIcons.xmark,
                                size: 14,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Building is attached automatically. Unit is sent only for unit scope.',
              style: AppTypography.bodySm.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                _error!,
                style: const TextStyle(color: CupertinoColors.systemRed),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              label: _isSubmitting ? 'Submitting…' : 'Submit request',
              onPressed: _isSubmitting ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }

  UnitOccupancy? _currentUnitForBuilding(
    ResidentSession? session,
    String? buildingId,
  ) {
    return ActiveContext.current(
      session,
      buildingIdOverride: buildingId,
    ).activeOccupancy;
  }

  UnitOccupancy? _primaryOccupancy(ResidentSession? session) {
    return ActiveContext.current(session).activeOccupancy;
  }
}

class _AssetPickerSheet extends ConsumerStatefulWidget {
  const _AssetPickerSheet({
    required this.buildingId,
    required this.service,
    required this.selectedAsset,
  });

  final String buildingId;
  final MaintenanceService service;
  final MaintenanceRequestAsset? selectedAsset;

  @override
  ConsumerState<_AssetPickerSheet> createState() => _AssetPickerSheetState();
}

class _AssetPickerSheetState extends ConsumerState<_AssetPickerSheet> {
  late final TextEditingController _searchController;
  Future<List<MaintenanceRequestAsset>>? _searchFuture;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim();

    return SafeArea(
      top: false,
      child: Container(
        height: MediaQuery.sizeOf(context).height * 0.72,
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.lg),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Select equipment',
                      style: AppTypography.title.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Icon(
                      CupertinoIcons.xmark_circle_fill,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: CupertinoSearchTextField(
                controller: _searchController,
                onChanged: (value) {
                  final next = value.trim();
                  setState(() {
                    if (next.length < 2) {
                      _searchFuture = null;
                    } else {
                      _searchFuture = widget.service.searchBuildingAssets(
                        widget.buildingId,
                        next,
                      );
                    }
                  });
                },
                placeholder: 'Search by name, code, location, category',
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: query.length < 2
                  ? Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Text(
                        'Type at least 2 characters to search equipment.',
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    )
                  : FutureBuilder<List<MaintenanceRequestAsset>>(
                      future: _searchFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CupertinoActivityIndicator(),
                          );
                        }

                        if (snapshot.hasError) {
                          return Padding(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            child: Text(
                              "Can't find it? Submit without selecting equipment.",
                              style: AppTypography.bodySm.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          );
                        }

                        final assets =
                            snapshot.data ?? const <MaintenanceRequestAsset>[];
                        if (assets.isEmpty) {
                          return Padding(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            child: Text(
                              "Can't find it? Submit without selecting equipment.",
                              style: AppTypography.bodySm.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          );
                        }

                        return ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.lg,
                            0,
                            AppSpacing.lg,
                            AppSpacing.lg,
                          ),
                          itemCount: assets.length + 1,
                          separatorBuilder: (_, index) =>
                              const SizedBox(height: AppSpacing.sm),
                          itemBuilder: (context, index) {
                            if (index == 0) {
                              return CupertinoButton(
                                padding: EdgeInsets.zero,
                                onPressed: () =>
                                    Navigator.of(context).pop(null),
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(AppSpacing.md),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.md,
                                    ),
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  child: Text(
                                    'Submit without selecting equipment',
                                    style: AppTypography.body.copyWith(
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              );
                            }

                            final asset = assets[index - 1];
                            final selected =
                                widget.selectedAsset?.id == asset.id;
                            return CupertinoButton(
                              padding: EdgeInsets.zero,
                              onPressed: () => Navigator.of(context).pop(asset),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(AppSpacing.md),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? _facebookBlue.withValues(alpha: 0.08)
                                      : AppColors.surface,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.md,
                                  ),
                                  border: Border.all(
                                    color: selected
                                        ? _facebookBlue
                                        : AppColors.border,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const FaIcon(
                                      FontAwesomeIcons.screwdriverWrench,
                                      size: 16,
                                      color: AppColors.textSecondary,
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            asset.name,
                                            style: AppTypography.body.copyWith(
                                              color: AppColors.textPrimary,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          const SizedBox(height: AppSpacing.xs),
                                          Text(
                                            [
                                                  if (asset
                                                          .assetCode
                                                          ?.isNotEmpty ==
                                                      true)
                                                    asset.assetCode!,
                                                  if (asset
                                                          .location
                                                          ?.isNotEmpty ==
                                                      true)
                                                    asset.location!,
                                                ].join(' • ').isNotEmpty
                                                ? [
                                                    if (asset
                                                            .assetCode
                                                            ?.isNotEmpty ==
                                                        true)
                                                      asset.assetCode!,
                                                    if (asset
                                                            .location
                                                            ?.isNotEmpty ==
                                                        true)
                                                      asset.location!,
                                                  ].join(' • ')
                                                : (asset.category?.isNotEmpty ==
                                                          true
                                                      ? asset.category!
                                                      : 'Equipment'),
                                            style: AppTypography.bodySm
                                                .copyWith(
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (selected)
                                      const Icon(
                                        CupertinoIcons.check_mark_circled_solid,
                                        color: _facebookBlue,
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScopeCard extends StatelessWidget {
  const _ScopeCard({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final _ScopeOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: selected
              ? _facebookBlue.withValues(alpha: 0.08)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: selected ? _facebookBlue : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            FaIcon(
              option.icon,
              size: 18,
              color: selected ? _facebookBlue : AppColors.textSecondary,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                option.label,
                style: AppTypography.body.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (selected)
              const Icon(
                CupertinoIcons.check_mark_circled_solid,
                color: _facebookBlue,
              ),
          ],
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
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
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.bodySm.copyWith(
            color: selected
                ? AppColors.primaryForeground
                : AppColors.textPrimary,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}
