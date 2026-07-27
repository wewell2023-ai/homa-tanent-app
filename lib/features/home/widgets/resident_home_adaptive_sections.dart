import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../core/debug/trace_ui_error.dart';
import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/app_card.dart';
import '../models/resident_dashboard.dart';
import 'home_quick_actions.dart';
import 'home_section_header.dart';
import '../../amenities/screens/my_reservations_screen.dart';
import '../../amenities/services/amenities_service.dart';
import '../../guest_suites/models/guest_suite.dart';
import '../../guest_suites/services/guest_suite_service.dart';
import '../../guest_suites/widgets/guest_suite_status.dart';
import '../../maintenance/models/maintenance_request.dart';
import '../../maintenance/providers/maintenance_provider.dart';
import '../../moves/models/move_models.dart';
import '../../moves/providers/move_provider.dart';
import '../../visitor_parking/services/visitor_parking_service.dart';
import '../../visitor_parking/widgets/visitor_parking_home_card.dart';

class ResidentHomeAdaptiveSections extends ConsumerWidget {
  const ResidentHomeAdaptiveSections({
    super.key,
    required this.buildingName,
    required this.dashboard,
    required this.navigate,
    required this.quickActions,
  });

  final String buildingName;
  final ResidentDashboard dashboard;
  final void Function(String deepLink) navigate;
  final List<HomeQuickAction> quickActions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final maintenanceAsync = ref.watch(myMaintenanceRequestsProvider);
    final activeMaintenance = _maintenanceItems(
      maintenanceAsync,
      onOpen: (id) => navigate('${RoutePaths.maintenance}/$id'),
    );
    final buildingIssueCards = _buildingIssueCards(
      maintenanceAsync,
      onOpen: (id) => navigate('${RoutePaths.maintenance}/$id'),
    );
    final guestSuiteReservationCard = _guestSuiteReservationCard(
      ref.watch(guestSuiteReservationsProvider),
      onOpen: (id) => navigate(RoutePaths.guestSuiteReservationDetailPath(id)),
    );

    final activeItems = <_HomeFeedItem>[
      ..._dashboardActionItems(dashboard.actionCenter, navigate: navigate),
      ...activeMaintenance,
      ..._moveItems(
        ref.watch(myMoveRequestsProvider),
        onOpen: () => navigate(RoutePaths.moves),
      ),
      ..._amenityActiveItems(
        ref.watch(myReservationsProvider),
        onOpen: () => navigate(RoutePaths.myReservations),
      ),
      ..._visitorParkingActiveItems(
        ref.watch(myVisitorPassesProvider),
        onOpen: (id) => navigate(RoutePaths.visitorPassDetailPath(id)),
      ),
    ];

    final upcomingReservations = <_HomeFeedItem>[
      ..._amenityUpcomingItems(ref.watch(myReservationsProvider)),
    ]..sort((a, b) => a.sortDate.compareTo(b.sortDate));

    final packageItems = _packageItems(dashboard.recentActivity);
    final sections = <Widget>[
      if (buildingIssueCards.isNotEmpty) ...[
        _BuildingIssueSection(
          cards: buildingIssueCards.take(2).toList(),
          onViewAll: () => navigate(RoutePaths.maintenance),
        ),
        const SizedBox(height: AppSpacing.xl),
      ],
      const VisitorParkingHomeCard(),
      const SizedBox(height: AppSpacing.xl),
      if (guestSuiteReservationCard != null) ...[
        guestSuiteReservationCard,
        const SizedBox(height: AppSpacing.xl),
      ],
      HomeQuickActionsRow(
        title: 'Quick access',
        icon: CupertinoIcons.square_grid_2x2_fill,
        actions: quickActions,
      ),
      if (activeItems.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.xl),
        _HomeItemSection(
          title: 'Active Items',
          icon: CupertinoIcons.circle_grid_3x3_fill,
          items: activeItems.take(6).toList(),
        ),
      ],
      if (upcomingReservations.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.xl),
        _HomeItemSection(
          title: 'Upcoming Reservations',
          icon: CupertinoIcons.calendar,
          items: upcomingReservations.take(6).toList(),
        ),
      ],
      if (packageItems.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.xl),
        _HomeItemSection(
          title: 'Packages & Deliveries',
          icon: CupertinoIcons.cube_box_fill,
          items: packageItems.take(4).toList(),
        ),
      ],
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: sections,
    );
  }
}

class _HomeItemSection extends StatelessWidget {
  const _HomeItemSection({
    required this.title,
    required this.icon,
    required this.items,
  });

  final String title;
  final IconData icon;
  final List<_HomeFeedItem> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomeSectionHeader(title: title, icon: icon),
        const SizedBox(height: AppSpacing.md),
        for (var i = 0; i < items.length; i++) ...[
          _HomeFeedCard(item: items[i]),
          if (i != items.length - 1) const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _HomeFeedCard extends StatelessWidget {
  const _HomeFeedCard({required this.item});

  final _HomeFeedItem item;

  @override
  Widget build(BuildContext context) {
    final card = AppCard(
      onTap: item.onTap,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: item.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(item.icon, color: item.color, size: 20),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: AppTypography.body.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (item.subtitle != null &&
                    item.subtitle!.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    item.subtitle!,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );

    return card;
  }
}

class _HomeFeedItem {
  const _HomeFeedItem({
    required this.title,
    required this.icon,
    required this.color,
    this.subtitle,
    this.onTap,
    required this.sortDate,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  final DateTime sortDate;
}

List<_HomeFeedItem> _dashboardActionItems(
  List<DashboardAction> actions, {
  required void Function(String deepLink) navigate,
}) {
  return actions.take(4).map((action) {
    return _HomeFeedItem(
      title: action.title,
      subtitle: action.subtitle,
      icon: _iconForAction(action.type),
      color: action.priority == 'high'
          ? CupertinoColors.systemRed
          : AppColors.accent,
      onTap: action.deepLink.isEmpty ? null : () => navigate(action.deepLink),
      sortDate: DateTime.tryParse(action.occurredAt ?? '') ?? DateTime.now(),
    );
  }).toList();
}

List<_HomeFeedItem> _maintenanceItems(
  AsyncValue<List<MaintenanceRequest>> asyncValue, {
  required void Function(String id) onOpen,
}) {
  return asyncValue.when(
    loading: () => const [],
    error: (error, stackTrace) {
      log401UiTrace(
        'ResidentHomeAdaptiveSections.maintenance',
        error,
        stackTrace: stackTrace,
      );
      return const [];
    },
    data: (items) {
      return items
          .where((request) => !_isBuildingIssue(request))
          .where((request) => !_isTerminal(request))
          .take(3)
          .map(
            (request) => _HomeFeedItem(
              title: request.title,
              subtitle: _maintenanceSubtitle(request),
              icon: request.workOrderId != null
                  ? CupertinoIcons.doc_text_fill
                  : CupertinoIcons.wrench_fill,
              color: request.workOrderId != null
                  ? const Color(0xFF2E6BFF)
                  : const Color(0xFFF59E0B),
              onTap: () => onOpen(request.id),
              sortDate:
                  DateTime.tryParse(request.requestedAt) ?? DateTime.now(),
            ),
          )
          .toList();
    },
  );
}

List<_BuildingIssueCardModel> _buildingIssueCards(
  AsyncValue<List<MaintenanceRequest>> asyncValue, {
  required void Function(String id) onOpen,
}) {
  return asyncValue.when(
    loading: () => const [],
    error: (error, stackTrace) {
      log401UiTrace(
        'ResidentHomeAdaptiveSections.buildingIssues',
        error,
        stackTrace: stackTrace,
      );
      return const [];
    },
    data: (items) {
      return items
          .where(_isBuildingIssue)
          .where((request) => !_isTerminal(request))
          .take(2)
          .map(
            (request) => _BuildingIssueCardModel(
              request: request,
              onOpen: () => onOpen(request.id),
            ),
          )
          .toList();
    },
  );
}

class _BuildingIssueSection extends StatelessWidget {
  const _BuildingIssueSection({required this.cards, required this.onViewAll});

  final List<_BuildingIssueCardModel> cards;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    if (cards.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomeSectionHeader(
          title: 'Reported',
          icon: CupertinoIcons.building_2_fill,
          onViewAll: onViewAll,
        ),
        const SizedBox(height: AppSpacing.md),
        for (var i = 0; i < cards.length; i++) ...[
          _BuildingIssueProcessCard(card: cards[i]),
          if (i != cards.length - 1) const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _BuildingIssueProcessCard extends StatelessWidget {
  const _BuildingIssueProcessCard({required this.card});

  final _BuildingIssueCardModel card;

  @override
  Widget build(BuildContext context) {
    final currentIndex = _maintenanceLifecycleIndex(card.request);
    const steps = [
      _LifecycleStep('Submitted'),
      _LifecycleStep('Review'),
      _LifecycleStep('Work'),
      _LifecycleStep('Schedule'),
      _LifecycleStep('Repair'),
      _LifecycleStep('Done'),
    ];
    return AppCard(
      onTap: card.onOpen,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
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
                    _buildingIssueIcon(card.request),
                    size: 28,
                    color: _buildingIssueAccent(card.request),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        card.request.title,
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
                        _maintenanceScopeLabel(card.request),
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
              steps: steps,
              currentIndex: currentIndex,
            ),
          ],
        ),
      ),
    );
  }
}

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

class _BuildingIssueCardModel {
  const _BuildingIssueCardModel({required this.request, required this.onOpen});

  final MaintenanceRequest request;
  final VoidCallback? onOpen;
}

IconData _buildingIssueIcon(MaintenanceRequest request) {
  return CupertinoIcons.wrench_fill;
}

Color _buildingIssueAccent(MaintenanceRequest request) {
  return switch (request.scope) {
    'parking' => const Color(0xFF0F766E),
    'amenity' => const Color(0xFF7C3AED),
    'unit' => const Color(0xFF2E6BFF),
    _ => const Color(0xFFFF453A),
  };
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

int _maintenanceLifecycleIndex(MaintenanceRequest request) {
  if (request.status == 'resolved' || request.status == 'closed') return 5;
  if (request.status == 'in_progress') return 4;
  if (_hasEvent(request, 'scheduled') ||
      _hasEventMessage(request, 'scheduled')) {
    return 3;
  }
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

List<_HomeFeedItem> _moveItems(
  AsyncValue<List<ResidentMoveRequest>> asyncValue, {
  required VoidCallback onOpen,
}) {
  return asyncValue.when(
    loading: () => const [],
    error: (error, stackTrace) {
      log401UiTrace(
        'ResidentHomeAdaptiveSections.moves',
        error,
        stackTrace: stackTrace,
      );
      return const [];
    },
    data: (items) {
      return items.take(3).map((move) {
        return _HomeFeedItem(
          title: move.moveTypeLabel,
          subtitle: _moveSubtitle(move),
          icon: FontAwesomeIcons.truckMoving,
          color: const Color(0xFF8B5CF6),
          onTap: onOpen,
          sortDate:
              DateTime.tryParse(move.scheduledDate ?? move.requestedDate) ??
              DateTime.now(),
        );
      }).toList();
    },
  );
}

List<_HomeFeedItem> _amenityActiveItems(
  AsyncValue<List<AmenityReservation>> asyncValue, {
  required VoidCallback onOpen,
}) {
  return asyncValue.when(
    loading: () => const [],
    error: (error, stackTrace) {
      log401UiTrace(
        'ResidentHomeAdaptiveSections.amenities',
        error,
        stackTrace: stackTrace,
      );
      return const [];
    },
    data: (items) {
      return items
          .where((reservation) => _isActiveReservation(reservation.status))
          .take(3)
          .map(
            (reservation) => _HomeFeedItem(
              title: reservation.amenity?.name ?? 'Amenity reservation',
              subtitle:
                  '${_formatReservationRange(reservation.startsAt, reservation.endsAt)} • ${_reservationStatusLabel(reservation.status)}',
              icon: CupertinoIcons.calendar,
              color: const Color(0xFF10B981),
              onTap: onOpen,
              sortDate:
                  DateTime.tryParse(reservation.startsAt) ?? DateTime.now(),
            ),
          )
          .toList();
    },
  );
}

List<_HomeFeedItem> _visitorParkingActiveItems(
  AsyncValue<List<VisitorParkingPass>> asyncValue, {
  required void Function(String id) onOpen,
}) {
  return asyncValue.when(
    loading: () => const [],
    error: (error, stackTrace) {
      log401UiTrace(
        'ResidentHomeAdaptiveSections.visitorParking',
        error,
        stackTrace: stackTrace,
      );
      return const [];
    },
    data: (items) {
      return items.take(2).map((pass) {
        return _HomeFeedItem(
          title: pass.licensePlate,
          subtitle:
              '${pass.status} • Expires ${formatPassDate(pass.expiresAtLocal)}',
          icon: CupertinoIcons.car_fill,
          color: const Color(0xFF1B4332),
          onTap: pass.id.isEmpty ? null : () => onOpen(pass.id),
          sortDate: pass.expiresAtLocal,
        );
      }).toList();
    },
  );
}

List<_HomeFeedItem> _amenityUpcomingItems(
  AsyncValue<List<AmenityReservation>> asyncValue,
) {
  return asyncValue.when(
    loading: () => const [],
    error: (error, stackTrace) {
      log401UiTrace(
        'ResidentHomeAdaptiveSections.amenityUpcoming',
        error,
        stackTrace: stackTrace,
      );
      return const [];
    },
    data: (items) {
      return items
          .where((reservation) => _isActiveReservation(reservation.status))
          .where((reservation) {
            final start = DateTime.tryParse(reservation.startsAt);
            if (start == null) return false;
            final today = DateTime.now();
            return !start.isBefore(
              DateTime(today.year, today.month, today.day),
            );
          })
          .take(3)
          .map(
            (reservation) => _HomeFeedItem(
              title: reservation.amenity?.name ?? 'Amenity reservation',
              subtitle: _formatReservationRange(
                reservation.startsAt,
                reservation.endsAt,
              ),
              icon: CupertinoIcons.calendar,
              color: const Color(0xFF10B981),
              sortDate:
                  DateTime.tryParse(reservation.startsAt) ?? DateTime.now(),
            ),
          )
          .toList();
    },
  );
}

Widget? _guestSuiteReservationCard(
  AsyncValue<List<GuestSuiteReservation>> asyncValue, {
  required void Function(String id) onOpen,
}) {
  return asyncValue.when(
    loading: () => null,
    error: (error, stackTrace) {
      log401UiTrace(
        'ResidentHomeAdaptiveSections.guestSuiteReservationCard',
        error,
        stackTrace: stackTrace,
      );
      return null;
    },
    data: (items) {
      final reservation = primaryGuestSuiteReservation(items);
      if (reservation == null) return null;
      return GuestSuiteHomeReservationCard(
        reservation: reservation,
        onTap: () => onOpen(reservation.id),
      );
    },
  );
}

List<_HomeFeedItem> _packageItems(List<DashboardActivity> items) {
  return items
      .where((item) {
        final source = item.source.toLowerCase();
        final title = item.title.toLowerCase();
        return source.contains('package') ||
            title.contains('package') ||
            title.contains('delivery');
      })
      .take(3)
      .map(
        (item) => _HomeFeedItem(
          title: item.title,
          subtitle: item.subtitle ?? item.occurredAt,
          icon: CupertinoIcons.cube_box_fill,
          color: const Color(0xFF5D6573),
          sortDate: DateTime.tryParse(item.occurredAt ?? '') ?? DateTime.now(),
        ),
      )
      .toList();
}

String _maintenanceSubtitle(MaintenanceRequest request) {
  final details = <String>[
    request.category,
    if (request.unitNumber != null && request.unitNumber!.isNotEmpty)
      'Unit ${request.unitNumber}',
    request.status,
  ];
  return details.where((part) => part.trim().isNotEmpty).join(' • ');
}

String _moveSubtitle(ResidentMoveRequest move) {
  final details = <String>[
    move.status,
    if (move.scheduledDate != null && move.scheduledDate!.isNotEmpty)
      move.scheduledDate!,
  ];
  return details.where((part) => part.trim().isNotEmpty).join(' • ');
}

String _formatReservationRange(String start, String end) {
  final startDate = DateTime.tryParse(start)?.toLocal();
  final endDate = DateTime.tryParse(end)?.toLocal();
  if (startDate == null || endDate == null) return 'Upcoming reservation';
  return '${formatShortDate(startDate)} - ${formatShortDate(endDate)}';
}

String formatShortDate(DateTime date) {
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
  return '${months[date.month - 1]} ${date.day}';
}

String _reservationStatusLabel(String status) {
  final normalized = status.trim().toLowerCase();
  return switch (normalized) {
    'approved' || 'confirmed' => 'Confirmed',
    'pending' => 'Pending',
    'cancelled' => 'Cancelled',
    'completed' => 'Completed',
    _ => normalized.isEmpty ? 'Reservation' : normalized,
  };
}

bool _isActiveReservation(String status) {
  final normalized = status.trim().toLowerCase();
  return normalized == 'pending' ||
      normalized == 'approved' ||
      normalized == 'confirmed';
}

bool _isTerminal(MaintenanceRequest request) {
  return request.status == 'resolved' ||
      request.status == 'closed' ||
      request.status == 'cancelled';
}

bool _isBuildingIssue(MaintenanceRequest request) {
  if (request.visibility == 'building') return true;
  if (request.scope == 'building') return true;
  if (request.unitId == null && request.scope != 'unit') return true;
  return false;
}

IconData _iconForAction(String type) {
  return switch (type) {
    'complete_verification' => CupertinoIcons.shield,
    'respond_to_conversation' => CupertinoIcons.chat_bubble_2,
    'pay_invoice' => CupertinoIcons.money_dollar_circle,
    'pending_unit_claim' => CupertinoIcons.clock,
    'accept_household_invite' => CupertinoIcons.person_2,
    _ => CupertinoIcons.exclamationmark_circle,
  };
}
