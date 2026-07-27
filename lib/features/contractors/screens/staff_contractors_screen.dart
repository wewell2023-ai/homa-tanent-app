import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../models/contractor.dart';
import '../services/contractor_service.dart';

class StaffContractorsScreen extends ConsumerStatefulWidget {
  const StaffContractorsScreen({super.key});

  @override
  ConsumerState<StaffContractorsScreen> createState() => _StaffContractorsScreenState();
}

class _StaffContractorsScreenState extends ConsumerState<StaffContractorsScreen> {
  final _searchController = TextEditingController();
  List<ContractorModel> _contractors = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load([String? search]) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await ref.read(contractorServiceProvider).list(search: search);
      if (!mounted) return;
      setState(() {
        _contractors = items;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load contractors.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('Contractors')),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: CupertinoSearchTextField(
                controller: _searchController,
                placeholder: 'Search contractors',
                onSubmitted: _load,
              ),
            ),
            Expanded(
              child: _loading
                  ? const LoadingIndicator()
                  : _error != null
                      ? ErrorState(message: _error!, onRetry: () => _load())
                      : ListView.separated(
                          itemCount: _contractors.length,
                          separatorBuilder: (_, index) => const SizedBox(height: AppSpacing.xs),
                          itemBuilder: (context, index) {
                            final contractor = _contractors[index];
                            return CupertinoButton(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.md,
                                vertical: AppSpacing.sm,
                              ),
                              onPressed: () => context.push(RoutePaths.staffContractorDetail(contractor.id)),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(contractor.companyName, style: AppTypography.label),
                                        Text(
                                          '${contractorCategoryLabel(contractor.category)} · ${contractorStatusLabel(contractor.status)}',
                                          style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (contractor.insuranceExpiringSoon || contractor.licenseExpiringSoon)
                                    const Icon(
                                      CupertinoIcons.exclamationmark_triangle,
                                      color: AppColors.warning,
                                      size: 16,
                                    ),
                                  const Icon(CupertinoIcons.chevron_right, size: 16),
                                ],
                              ),
                            );
                          },
                        ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Text(
                'Read-only view (S12.1)',
                style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StaffContractorDetailScreen extends ConsumerStatefulWidget {
  const StaffContractorDetailScreen({super.key, required this.contractorId});

  final String contractorId;

  @override
  ConsumerState<StaffContractorDetailScreen> createState() => _StaffContractorDetailScreenState();
}

class _StaffContractorDetailScreenState extends ConsumerState<StaffContractorDetailScreen> {
  ContractorModel? _contractor;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final contractor = await ref.read(contractorServiceProvider).getById(widget.contractorId);
      if (!mounted) return;
      setState(() {
        _contractor = contractor;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load contractor.';
        _loading = false;
      });
    }
  }

  Future<void> _launch(Uri uri) async {
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    final contractor = _contractor;

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('Contractor')),
      child: SafeArea(
        child: _loading
            ? const LoadingIndicator()
            : _error != null
                ? ErrorState(message: _error!, onRetry: _load)
                : contractor == null
                    ? const Center(child: Text('Contractor not found'))
                    : ListView(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        children: [
                          Text(contractor.companyName, style: AppTypography.title),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            '${contractorCategoryLabel(contractor.category)} · ${contractorStatusLabel(contractor.status)}',
                            style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                          ),
                          if (contractor.insuranceExpiringSoon || contractor.licenseExpiringSoon) ...[
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'Credentials expiring soon',
                              style: AppTypography.caption.copyWith(color: AppColors.warning),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.lg),
                          if (contractor.contactName != null)
                            Text('Contact: ${contractor.contactName}', style: AppTypography.body),
                          if (contractor.address != null)
                            Text('Address: ${contractor.address}', style: AppTypography.body),
                          if (contractor.phone != null) ...[
                            const SizedBox(height: AppSpacing.md),
                            CupertinoButton(
                              padding: EdgeInsets.zero,
                              onPressed: () => _launch(Uri(scheme: 'tel', path: contractor.phone)),
                              child: Text(
                                'Call ${contractor.phone}',
                                style: AppTypography.body.copyWith(color: AppColors.primary),
                              ),
                            ),
                          ],
                          if (contractor.emergencyPhone != null)
                            CupertinoButton(
                              padding: EdgeInsets.zero,
                              onPressed: () => _launch(Uri(scheme: 'tel', path: contractor.emergencyPhone)),
                              child: Text(
                                'Emergency ${contractor.emergencyPhone}',
                                style: AppTypography.body.copyWith(color: AppColors.primary),
                              ),
                            ),
                          if (contractor.email != null)
                            CupertinoButton(
                              padding: EdgeInsets.zero,
                              onPressed: () => _launch(Uri(scheme: 'mailto', path: contractor.email)),
                              child: Text(
                                'Email ${contractor.email}',
                                style: AppTypography.body.copyWith(color: AppColors.primary),
                              ),
                            ),
                          const SizedBox(height: AppSpacing.lg),
                          Text('Insurance expiry: ${contractor.insuranceExpiryDate ?? "—"}', style: AppTypography.caption),
                          Text('License expiry: ${contractor.licenseExpiryDate ?? "—"}', style: AppTypography.caption),
                          Text('Work orders: ${contractor.assignedWorkOrdersCount}', style: AppTypography.caption),
                          Text('Associated assets: ${contractor.associatedAssetsCount}', style: AppTypography.caption),
                          if (contractor.preferredAssets.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.lg),
                            Text('Assigned assets', style: AppTypography.title),
                            const SizedBox(height: AppSpacing.sm),
                            ...contractor.preferredAssets.map(
                              (asset) => CupertinoButton(
                                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                                onPressed: () => context.push(RoutePaths.staffAssetDetail(asset.id)),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(asset.name, style: AppTypography.label),
                                          Text(
                                            [
                                              if (asset.assetCode != null) asset.assetCode,
                                              if (asset.location != null) asset.location,
                                            ].join(' · '),
                                            style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(CupertinoIcons.chevron_right, size: 16),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
      ),
    );
  }
}
