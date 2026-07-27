import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/active_building_provider.dart';
import '../../../../design_system/design_system.dart';
import '../../../../widgets/loading_indicator.dart';
import '../domain/local_ai_runtime.dart';
import '../domain/on_device_model_runtime.dart';
import '../domain/on_device_model_runtime_selector.dart';
import '../data/local_knowledge_store.dart';

class LocalAiDebugPage extends ConsumerStatefulWidget {
  const LocalAiDebugPage({super.key});

  @override
  ConsumerState<LocalAiDebugPage> createState() => _LocalAiDebugPageState();
}

class _LocalAiDebugPageState extends ConsumerState<LocalAiDebugPage> {
  final TextEditingController _messageController = TextEditingController(
    text: 'What are the building rules about noise?',
  );
  final TextEditingController _buildingIdController = TextEditingController();

  LocalAiRuntimeResult? _result;
  String? _status;
  String? _runtimeStatusMessage;
  bool _loading = false;

  @override
  void dispose() {
    _messageController.dispose();
    _buildingIdController.dispose();
    super.dispose();
  }

  Future<void> _syncPack() async {
    final runtime = ref.read(localAiRuntimeProvider);
    final buildingId = _effectiveBuildingId;
    if (buildingId == null || buildingId.isEmpty) {
      setState(() => _status = 'Set a building id first.');
      return;
    }

    setState(() {
      _loading = true;
      _status = null;
    });

    try {
      await runtime.syncPack(buildingId: buildingId);
      final version = await ref.read(localKnowledgeStoreProvider).version();
      setState(() => _status = 'Synced pack version ${version ?? '(unknown)'}');
    } catch (error) {
      setState(() => _status = error.toString());
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _warmUpModel() async {
    final runtime = ref.read(onDeviceModelRuntimeProvider);
    setState(() {
      _loading = true;
      _runtimeStatusMessage = null;
    });

    try {
      await runtime.warmUp();
      setState(() => _runtimeStatusMessage = 'Model warm-up completed.');
    } catch (error) {
      setState(() => _runtimeStatusMessage = error.toString());
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _run() async {
    final message = _messageController.text.trim();
    if (message.isEmpty) return;

    final buildingId = _effectiveBuildingId;

    setState(() {
      _loading = true;
      _status = null;
      _result = null;
    });

    try {
      final result = await ref
          .read(localAiRuntimeProvider)
          .processMessage(message, buildingId: buildingId);
      setState(() => _result = result);
    } catch (error) {
      setState(() => _status = error.toString());
    } finally {
      setState(() => _loading = false);
    }
  }

  String? get _effectiveBuildingId {
    final manual = _buildingIdController.text.trim();
    if (manual.isNotEmpty) return manual;
    return ref.read(activeBuildingIdProvider);
  }

  @override
  Widget build(BuildContext context) {
    final activeBuildingId = ref.watch(activeBuildingIdProvider);
    final store = ref.watch(localKnowledgeStoreProvider);

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Local AI Debug'),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Text(
              'Phase 4 local AI shell',
              style: AppTypography.title.copyWith(color: AppColors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Read-only local routing, keyword search, and pack sync.',
              style: AppTypography.body.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Active building',
              style: AppTypography.label.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            _InfoCard(
              child: Text(
                activeBuildingId ?? 'No active building selected',
                style: AppTypography.body.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Override building id',
              style: AppTypography.label.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            CupertinoTextField(
              controller: _buildingIdController,
              placeholder: 'Optional building UUID',
              padding: const EdgeInsets.all(AppSpacing.md),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Message',
              style: AppTypography.label.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            CupertinoTextField(
              controller: _messageController,
              maxLines: 4,
              padding: const EdgeInsets.all(AppSpacing.md),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: CupertinoButton.filled(
                    onPressed: _loading ? null : _syncPack,
                    child: Text(_loading ? 'Working…' : 'Sync Pack'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: CupertinoButton(
                    onPressed: _loading ? null : _run,
                    color: AppColors.surface,
                    child: const Text('Run Local AI'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            _ModelStatusCard(
              runtime: ref.watch(onDeviceModelRuntimeProvider),
              onWarmUp: _loading ? null : _warmUpModel,
            ),
            if (_runtimeStatusMessage != null) ...[
              const SizedBox(height: AppSpacing.sm),
              _InfoCard(
                child: Text(
                  _runtimeStatusMessage!,
                  style: AppTypography.body.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            FutureBuilder<bool>(
              future: store.isStale(),
              builder: (context, snapshot) {
                final stale = snapshot.data;
                return _InfoCard(
                  child: Text(
                    stale == null
                        ? 'Checking local store…'
                        : stale
                        ? 'Stored pack is stale or missing.'
                        : 'Stored pack looks fresh.',
                    style: AppTypography.body.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                );
              },
            ),
            if (_status != null) ...[
              const SizedBox(height: AppSpacing.md),
              _InfoCard(
                child: Text(
                  _status!,
                  style: AppTypography.body.copyWith(color: AppColors.error),
                ),
              ),
            ],
            if (_result != null) ...[
              const SizedBox(height: AppSpacing.lg),
              _InfoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Response origin: ${_result!.origin.value}',
                      style: AppTypography.title.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      _result!.answer,
                      style: AppTypography.body.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Route: ${_result!.routeDecision.route.name} · Confidence: ${_result!.routeDecision.confidence.toStringAsFixed(2)}',
                      style: AppTypography.bodySm.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (_result!.modelStatus != null) ...[
                      Text(
                        'Model status: ${_result!.modelStatus!.ready ? 'ready' : 'not ready'} · runtime: ${_result!.modelStatus!.runtimeName} · model: ${_result!.modelStatus!.modelName}',
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                    Text(
                      'Intent: ${_result!.intent.intentType.name} · Cloud action: ${_result!.intent.requiresCloudAction}',
                      style: AppTypography.bodySm.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (_result!.searchResults.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Matched sources',
                        style: AppTypography.label.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      ..._result!.searchResults.map(
                        (result) => Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                          child: Text(
                            '• [${result.sourceType}] ${result.title} — ${result.excerpt}',
                            style: AppTypography.bodySm.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            const LoadingIndicator(variant: LoadingVariant.spinner),
          ],
        ),
      ),
    );
  }
}

class _ModelStatusCard extends ConsumerWidget {
  const _ModelStatusCard({required this.runtime, required this.onWarmUp});

  final OnDeviceModelRuntime runtime;
  final VoidCallback? onWarmUp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selector = ref.watch(onDeviceModelRuntimeSelectorProvider);

    return FutureBuilder<OnDeviceModelStatus>(
      future: runtime.getStatus(),
      builder: (context, snapshot) {
        final status = snapshot.data;

        return _InfoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Local model runtime',
                style: AppTypography.title.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Selected type: ${selector.localModelRuntimeType}',
                style: AppTypography.bodySm.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              if (status == null)
                Text(
                  'Loading runtime status…',
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.textSecondary,
                  ),
                )
              else ...[
                Text(
                  'Runtime: ${status.runtimeName} · Model: ${status.modelName}',
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  'Available: ${status.available} · Downloaded: ${status.downloaded} · Ready: ${status.ready} · Warming up: ${status.warmingUp} · Unsupported: ${status.unsupported}',
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                if (status.reason.isNotEmpty)
                  Text(
                    status.reason,
                    style: AppTypography.bodySm.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
              const SizedBox(height: AppSpacing.sm),
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: onWarmUp,
                child: const Text('Warm Up Model'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}
