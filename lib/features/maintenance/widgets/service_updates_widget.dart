import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/debug/trace_ui_error.dart';
import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/app_card.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/maintenance_request.dart';
import '../services/maintenance_service.dart';

enum ServiceUpdatesScope { building, unit }

class ServiceUpdatesWidget extends ConsumerWidget {
  const ServiceUpdatesWidget({super.key, required this.scope, this.unitNumber});

  final ServiceUpdatesScope scope;
  final String? unitNumber;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final updates = ref.watch(_serviceUpdatesProvider(scope));
    final currentUser = ref.watch(authProvider).resident?.user;

    return updates.when(
      loading: () => const _ServiceUpdatesSkeleton(),
      error: (error, stackTrace) {
        log401UiTrace(
          'ServiceUpdatesWidget.updates',
          error,
          stackTrace: stackTrace,
        );
        return const SizedBox.shrink();
      },
      data: (items) {
        final filtered = _filterItems(items);
        if (filtered.isEmpty) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: const Icon(
                          CupertinoIcons.wrench_fill,
                          size: 18,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Service',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: () => context.push(RoutePaths.maintenance),
                  child: Text(
                    'View all',
                    style: AppTypography.label.copyWith(color: AppColors.accent),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Column(
              children: [
                for (final item in filtered.take(3))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _ServiceUpdateCard(
                      request: item,
                      currentUserId: currentUser?.id,
                      currentUserName: currentUser?.name,
                      onTap: () => context.push('/maintenance/${item.id}'),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }

  List<MaintenanceRequest> _filterItems(List<MaintenanceRequest> items) {
    final filtered = items.where((request) {
      if (_isTerminal(request)) return false;
      if (scope == ServiceUpdatesScope.building) {
        return request.visibility == 'building' ||
            (request.scope != 'unit' && request.unitId == null);
      }

      if (unitNumber != null && unitNumber!.isNotEmpty) {
        return request.unitNumber == unitNumber;
      }
      return request.scope == 'unit' || request.unitId != null;
    }).toList();

    filtered.sort((a, b) => _lastUpdateAt(b).compareTo(_lastUpdateAt(a)));
    return filtered;
  }
}

final _serviceUpdatesProvider = FutureProvider.autoDispose
    .family<List<MaintenanceRequest>, ServiceUpdatesScope>((ref, scope) async {
      final service = ref.watch(maintenanceServiceProvider);
      return service.listMy(
        includeLegacyBuildingIssues: scope == ServiceUpdatesScope.building,
      );
    });

class _ServiceUpdateCard extends StatelessWidget {
  const _ServiceUpdateCard({
    required this.request,
    required this.onTap,
    this.currentUserId,
    this.currentUserName,
  });

  final MaintenanceRequest request;
  final VoidCallback onTap;
  final String? currentUserId;
  final String? currentUserName;

  @override
  Widget build(BuildContext context) {
    final currentStep = _currentLifecycleIndex(request);
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F8FA),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Icon(
                  CupertinoIcons.wrench_fill,
                  size: 28,
                  color: _maintenanceAccent(request),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.title.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _maintenanceScopeLabel(request),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _HorizontalMaintenanceTimeline(
            steps: _timelineSteps,
            currentIndex: currentStep,
          ),
        ],
      ),
    );
  }
}

const _timelineSteps = [
  _LifecycleStep('Submitted'),
  _LifecycleStep('Review'),
  _LifecycleStep('Work'),
  _LifecycleStep('Schedule'),
  _LifecycleStep('Repair'),
  _LifecycleStep('Done'),
];

class _LifecycleStep {
  const _LifecycleStep(this.label);

  final String label;
}

class _HorizontalMaintenanceTimeline extends StatelessWidget {
  const _HorizontalMaintenanceTimeline({
    required this.steps,
    required this.currentIndex,
  });

  final List<_LifecycleStep> steps;
  final int currentIndex;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cellWidth = constraints.maxWidth / steps.length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                for (var i = 0; i < steps.length; i++) ...[
                  SizedBox(
                    width: cellWidth,
                    child: Row(
                      children: [
                        if (i == 0) const SizedBox(width: 1),
                        if (i > 0)
                          Expanded(
                            child: Container(
                              height: 2,
                              color: i <= currentIndex
                                  ? _timelineColor(i - 1)
                                  : const Color(0xFFE2E8F0),
                            ),
                          ),
                        _TimelineDot(
                          color: _timelineColor(i),
                          active: i <= currentIndex,
                          completed: i < currentIndex,
                        ),
                        if (i < steps.length - 1)
                          Expanded(
                            child: Container(
                              height: 2,
                              color: i < currentIndex
                                  ? _timelineColor(i)
                                  : const Color(0xFFE2E8F0),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                for (var i = 0; i < steps.length; i++)
                  SizedBox(
                    width: cellWidth,
                    child: Text(
                      steps[i].label,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        color: i <= currentIndex
                            ? _timelineColor(i)
                            : AppColors.textSecondary,
                        fontWeight: i == currentIndex
                            ? FontWeight.w700
                            : FontWeight.w500,
                        fontSize: 10,
                        height: 1,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _TimelineDot extends StatelessWidget {
  const _TimelineDot({
    required this.color,
    required this.active,
    required this.completed,
  });

  final Color color;
  final bool active;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        color: active ? color : CupertinoColors.white,
        shape: BoxShape.circle,
        border: Border.all(
          color: active ? color : const Color(0xFFCBD5E1),
          width: 1.5,
        ),
        boxShadow: completed
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.12),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : const [],
      ),
      child: completed
          ? const Icon(
              CupertinoIcons.check_mark,
              size: 8,
              color: CupertinoColors.white,
            )
          : null,
    );
  }
}

Color _timelineColor(int index) {
  return switch (index) {
    0 => const Color(0xFF2E6BFF),
    1 => const Color(0xFFF59E0B),
    2 => const Color(0xFF8B5CF6),
    3 => const Color(0xFF14B8A6),
    4 => const Color(0xFF16A34A),
    _ => const Color(0xFF64748B),
  };
}

Color _maintenanceAccent(MaintenanceRequest request) {
  return switch (request.scope) {
    'parking' => const Color(0xFF0F766E),
    'amenity' => const Color(0xFF7C3AED),
    'unit' => const Color(0xFF2E6BFF),
    _ => const Color(0xFFFF453A),
  };
}

String _maintenanceScopeLabel(MaintenanceRequest request) {
  if (request.asset != null) return request.asset!.name;
  if (request.scope == 'unit' && request.unitNumber != null) {
    return 'Unit ${request.unitNumber}';
  }
  return switch (request.scope) {
    'unit' => 'My Unit',
    'building' => 'Building / Common Area',
    'asset' => 'Building Equipment',
    'amenity' => 'Amenity',
    'parking' => 'Parking',
    'storage' => 'Storage',
    _ => 'Other',
  };
}

class _ServiceUpdatesSkeleton extends StatelessWidget {
  const _ServiceUpdatesSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 118,
      decoration: BoxDecoration(
        color: AppColors.muted,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
    );
  }
}

bool _isTerminal(MaintenanceRequest request) {
  return request.status == 'resolved' ||
      request.status == 'closed' ||
      request.status == 'cancelled';
}

int _currentLifecycleIndex(MaintenanceRequest request) {
  if (request.status == 'resolved' || request.status == 'closed') return 5;
  if (request.status == 'in_progress') return 4;
  if (_hasEventMessage(request, 'scheduled')) return 3;
  if (request.workOrderId != null ||
      request.triageStatus == 'converted' ||
      request.triageStatus == 'merged' ||
      _hasEvent(request, 'assigned')) {
    return 2;
  }
  if (request.confirmedAt != null ||
      request.triageStatus == 'under_review' ||
      _hasEvent(request, 'confirmed')) {
    return 1;
  }
  return 0;
}

bool _hasEvent(MaintenanceRequest request, String type) {
  return request.events.any((event) => event.type == type);
}

bool _hasEventMessage(MaintenanceRequest request, String value) {
  return request.events.any(
    (event) => (event.message ?? '').toLowerCase().contains(value),
  );
}

DateTime _lastUpdateAt(MaintenanceRequest request) {
  final eventDates = request.events
      .map((event) => DateTime.tryParse(event.createdAt ?? ''))
      .whereType<DateTime>()
      .toList();
  if (eventDates.isNotEmpty) {
    eventDates.sort();
    return eventDates.last.toLocal();
  }
  return DateTime.tryParse(request.requestedAt)?.toLocal() ?? DateTime.now();
}
