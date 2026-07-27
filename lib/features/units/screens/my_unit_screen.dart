import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../../../core/active_building_provider.dart';
import '../../../core/selected_unit_provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/utils/property_access.dart';
import '../../announcements/services/announcements_service.dart';
import '../../home/providers/home_providers.dart';
import '../../home/widgets/home_quick_actions.dart';
import '../../home/widgets/home_section_header.dart';
import '../../announcements/widgets/announcement_badges.dart';
import '../../maintenance/models/maintenance_request.dart';
import '../../maintenance/providers/maintenance_provider.dart';
import '../../maintenance/widgets/service_updates_widget.dart';
import '../../moves/providers/move_provider.dart';
import '../../moves/utils/move_helpers.dart';
import '../../moves/widgets/move_home_card.dart';
import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../../../core/unit_selection_storage.dart';
import '../../../widgets/tab_shell_padding.dart';
import '../../../widgets/app_shimmer.dart';
import '../../../widgets/skeleton_loader.dart';
import '../services/units_service.dart';

class MyUnitScreen extends ConsumerStatefulWidget {
  const MyUnitScreen({super.key});

  @override
  ConsumerState<MyUnitScreen> createState() => _MyUnitScreenState();
}

class _MyUnitScreenState extends ConsumerState<MyUnitScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.invalidate(_myUnitsProvider);
      ref.invalidate(unitAnnouncementsProvider);
    });
  }

  Future<void> _openUnitSwitcher({
    required List<Map<String, dynamic>> units,
    required String currentUnitId,
  }) async {
    if (units.isEmpty) return;

    await showCupertinoModalPopup<void>(
      context: context,
      builder: (modalContext) {
        return CupertinoActionSheet(
          title: const Text('Switch unit'),
          message: const Text('Choose a unit in this building.'),
          actions: units.map((unit) {
            final unitId = unit['unit_id']?.toString();
            final unitNumber = unit['unit_number']?.toString() ?? unitId ?? '—';
            final roleLabel = PropertyAccess.fromSession(
              session: ref.read(authProvider).resident,
              unitId: unitId,
              buildingId: unit['building_id']?.toString(),
            ).productRoleLabel;
            final isSelected = unitId == currentUnitId;

            return CupertinoActionSheetAction(
              onPressed: () {
                if (unitId == null) return;
                Navigator.of(modalContext).pop();
                ref.read(selectedActiveUnitIdProvider.notifier).state = unitId;
                final auth = ref.read(authProvider);
                final resident = auth.resident;
                final buildingId = unit['building_id']?.toString();
                if (resident != null &&
                    buildingId != null &&
                    buildingId.isNotEmpty) {
                  unawaited(
                    ResidentUnitSelectionStorage().write(
                      userId: resident.user.id,
                      buildingId: buildingId,
                      unitId: unitId,
                    ),
                  );
                }
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '$unitNumber · $roleLabel',
                      textAlign: TextAlign.start,
                    ),
                  ),
                  if (isSelected)
                    const Icon(CupertinoIcons.check_mark, size: 18),
                ],
              ),
            );
          }).toList(),
          cancelButton: CupertinoActionSheetAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(modalContext).pop(),
            child: const Text('Cancel'),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    if (!auth.isAuthenticated) {
      return const CupertinoPageScaffold(
        backgroundColor: CupertinoColors.systemGrey6,
        child: _UnitScreenSkeleton(),
      );
    }

    final unitsFuture = ref.watch(_myUnitsProvider);
    final activeUnitId = ref.watch(activeUnitIdProvider);
    final announcementsAsync = ref.watch(unitAnnouncementsProvider);
    final serviceRequestsAsync = ref.watch(myMaintenanceRequestsProvider);
    final moveRequestsAsync = ref.watch(myMoveRequestsProvider);

    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGrey6,
      child: unitsFuture.when(
        data: (units) {
          debugPrint('========== MY UNIT API ==========');
          debugPrint('Units count: ${units.length}');
          debugPrint('Units payload: $units');
          debugPrint('================================');
          final unit = _selectedUnit(units, activeUnitId);
          final unitId = unit['unit_id']?.toString();
          final buildingId = unit['building_id']?.toString();
          final unitNumber =
              unit['unit_number']?.toString() ??
              unit['unit_id']?.toString() ??
              '—';
          final resident = ref.watch(authProvider).resident;
          final access = PropertyAccess.fromSession(
            session: resident,
            unitId: unitId,
            buildingId: buildingId,
          );

          // log mapped unit used by UI
          debugPrint('Mapped unit used by UI: $unit');
          if (kDebugMode) {
            debugPrint(
              'UNIT_CONTEXT unit_id=$unitId '
              'unit_number=$unitNumber '
              'buildingId=$buildingId '
              'occupancyRole=${access.productRoleLabel.toLowerCase()}',
            );
          }
          final buildingName =
              unit['building_name']?.toString() ?? 'My Building';

          // prefer injected first_name (from auth.me user.name) else try 'name' or fallback
          String firstName = 'Resident';
          if (unit['first_name'] != null &&
              unit['first_name'].toString().isNotEmpty) {
            firstName = unit['first_name'].toString();
          } else if (unit['name'] != null &&
              unit['name'].toString().isNotEmpty) {
            firstName = unit['name'].toString();
          }

          final buzzerCode = unit['buzzer_code']?.toString() ?? '—';

          // parking: prefer parking_slot_number, else assigned stall numbers, else legacy keys
          String parking = _formatParkingLabel(unit);
          String locker = _formatLockerLabel(unit);

          final occupancy = access.activeOccupancy;
          final isOperationalOccupancy = occupancy?.isOperational ?? true;
          final sameBuildingUnits = _unitsForBuilding(
            units,
            buildingId: buildingId,
          );
          final visibleSections = <Widget>[];
          final unitAnnouncements =
              announcementsAsync.asData?.value ??
              const <BuildingAnnouncement>[];
          if (kDebugMode) {
            debugPrint(
              'UI_TITLES=${unitAnnouncements.map((a) => a.title).toList()}',
            );
          }

          if (unitAnnouncements.isNotEmpty) {
            visibleSections.add(
              _UnitSpecificAnnouncementsSection(
                announcements: unitAnnouncements,
                onOpen: (id) =>
                    context.push(RoutePaths.announcementDetailPath(id)),
              ),
            );
          }

          final serviceRequests = serviceRequestsAsync.asData?.value;
          if (serviceRequests != null &&
              _hasVisibleServiceRequests(
                serviceRequests,
                unitNumber: unitNumber == '—' ? null : unitNumber,
              )) {
            visibleSections.add(
              ServiceUpdatesWidget(
                scope: ServiceUpdatesScope.unit,
                unitNumber: unitNumber == '—' ? null : unitNumber,
              ),
            );
          }

          final moveRequests = moveRequestsAsync.asData?.value;
          final activeMove = moveRequests == null
              ? null
              : primaryActiveMove(
                  moveRequests,
                  unitNumber: unitNumber == '—' ? null : unitNumber,
                );
          if (activeMove != null) {
            visibleSections.add(
              MoveUnitCard(unitNumber: unitNumber == '—' ? null : unitNumber),
            );
          }

          final quickActions = _myUnitQuickActions(
            context: context,
            access: access,
            unitId: unitId,
          );
          if (quickActions.isNotEmpty && isOperationalOccupancy) {
            visibleSections.add(_UnitQuickAccessSection(actions: quickActions));
          }

          if (!isOperationalOccupancy) {
            visibleSections.add(
              _OccupancyAccessBanner(
                startDate: occupancy?.occupancyStartDate,
                lifecycleStatus: occupancy?.lifecycleStatus,
              ),
            );
          }

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: SizedBox(
                  height: _heroImageHeight + _heroStatsOverflow,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      SizedBox(
                        height: _heroImageHeight,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            image: const DecorationImage(
                              image: AssetImage(
                                'lib/features/assets/images/unit.png',
                              ),
                              fit: BoxFit.cover,
                            ),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0.60),
                                Colors.black.withValues(alpha: 0.28),
                              ],
                            ),
                          ),
                          child: const SizedBox.expand(),
                        ),
                      ),
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: _heroImageHeight,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.black.withValues(alpha: 0.28),
                                  Colors.black.withValues(alpha: 0.18),
                                  Colors.black.withValues(alpha: 0.42),
                                ],
                                stops: const [0.0, 0.45, 1.0],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: MediaQuery.of(context).padding.top + 12,
                        left: 16,
                        right: 16,
                        child: Row(
                          children: [
                            Expanded(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    CupertinoIcons.building_2_fill,
                                    color: CupertinoColors.white,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    buildingName,
                                    style: const TextStyle(
                                      color: CupertinoColors.white,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      Positioned.fill(
                        left: 20,
                        right: 20,
                        top: 0,
                        bottom: 0,
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Text(
                                'Welcome home',
                                style: TextStyle(
                                  color: CupertinoColors.white.withValues(
                                    alpha: 0.85,
                                  ),
                                  fontSize: 22,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.4,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                firstName,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: CupertinoColors.white,
                                  fontSize: 36,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 10),
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _openUnitSwitcher(
                                  units: sameBuildingUnits,
                                  currentUnitId: activeUnitId ?? unitId ?? '',
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.18,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Unit $unitNumber · ${access.productRoleLabel}',
                                        style: const TextStyle(
                                          color: CupertinoColors.white,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      const Icon(
                                        CupertinoIcons.chevron_down,
                                        color: CupertinoColors.white,
                                        size: 15,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      Positioned(
                        left: 20,
                        right: 20,
                        bottom: 0,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(32),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                vertical: 22,
                                horizontal: 20,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Colors.white.withValues(alpha: 0.14),
                                    Colors.white.withValues(alpha: 0.04),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(32),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.14),
                                  width: 1.2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.12),
                                    blurRadius: 40,
                                    offset: const Offset(0, 20),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceAround,
                                children: [
                                  Expanded(
                                    child: _GlassStat(
                                      emoji: '',
                                      icon: CupertinoIcons
                                          .dot_radiowaves_left_right,
                                      label: 'BUZZER',
                                      value: buzzerCode,
                                    ),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 50,
                                    color: Colors.white.withValues(alpha: 0.15),
                                  ),
                                  Expanded(
                                    child: _GlassStat(
                                      emoji: '',
                                      icon: CupertinoIcons.car_detailed,
                                      label: 'PARKING',
                                      value: parking,
                                    ),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 50,
                                    color: Colors.white.withValues(alpha: 0.15),
                                  ),
                                  Expanded(
                                    child: _GlassStat(
                                      emoji: '',
                                      icon: FontAwesomeIcons.doorClosed,
                                      label: 'LOCKER',
                                      value: locker,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: TabShellPadding.scroll(
                    context,
                    base: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (visibleSections.isNotEmpty)
                        const SizedBox(height: 24),
                      ..._withVisibleSectionSpacing(visibleSections),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
        loading: () {
          debugPrint('MyUnitScreen -> loading units');
          return const CupertinoPageScaffold(
            backgroundColor: CupertinoColors.systemGrey6,
            child: _UnitScreenSkeleton(),
          );
        },
        error: (e, st) {
          debugPrint('MyUnitScreen ERROR: $e');
          debugPrintStack(stackTrace: st);
          return Center(child: Text('Failed to load unit: $e'));
        },
      ),
    );
  }

  Map<String, dynamic> _selectedUnit(
    List<Map<String, dynamic>> units,
    String? selectedUnitId,
  ) {
    if (units.isEmpty) return <String, dynamic>{};

    if (selectedUnitId != null && selectedUnitId.isNotEmpty) {
      for (final unit in units) {
        if (unit['unit_id']?.toString() == selectedUnitId) {
          return unit;
        }
      }
    }

    for (final unit in units) {
      if (unit['active_unit'] == true) {
        return unit;
      }
    }

    return units.first;
  }

  List<Map<String, dynamic>> _unitsForBuilding(
    List<Map<String, dynamic>> units, {
    required String? buildingId,
  }) {
    if (buildingId == null || buildingId.isEmpty) {
      return units;
    }

    return units
        .where((unit) => unit['building_id']?.toString() == buildingId)
        .toList();
  }
}

class _UnitScreenSkeleton extends StatelessWidget {
  const _UnitScreenSkeleton();

  @override
  Widget build(BuildContext context) {
    return AppShimmer.wrap(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Padding(
          padding: TabShellPadding.scroll(
            context,
            base: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _UnitHeroSkeleton(),
              const SizedBox(height: 24),
              const _SkeletonSectionHeader(width: 132),
              const SizedBox(height: AppSpacing.md),
              const _AnnouncementCarouselSkeleton(),
              const SizedBox(height: 24),
              const _SkeletonSectionHeader(width: 110, trailingWidth: 54),
              const SizedBox(height: AppSpacing.md),
              const _ServiceProcessSkeletonCard(height: 156),
              const SizedBox(height: 24),
              const _SkeletonSectionHeader(width: 102, trailingWidth: 54),
              const SizedBox(height: AppSpacing.md),
              const _ServiceProcessSkeletonCard(height: 156),
              const SizedBox(height: 24),
              const _SkeletonSectionHeader(width: 132),
              const SizedBox(height: AppSpacing.md),
              const _QuickAccessSkeletonGrid(),
            ],
          ),
        ),
      ),
    );
  }
}

class _UnitHeroSkeleton extends StatelessWidget {
  const _UnitHeroSkeleton();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _heroImageHeight + _heroStatsOverflow,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const SkeletonBox(height: _heroImageHeight, radius: AppRadius.lg),
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Row(
              children: [
                const SkeletonBox(width: 102, height: 18),
                const Spacer(),
                const SkeletonBox(width: 78, height: 18),
              ],
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            top: 110,
            child: Column(
              children: [
                const SkeletonBox(width: 112, height: 16),
                const SizedBox(height: 8),
                const SkeletonBox(width: 130, height: 34, radius: AppRadius.md),
                const SizedBox(height: 10),
                const SkeletonBox(width: 150, height: 24, radius: AppRadius.md),
              ],
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 0,
            child: const SkeletonAppCard(
              height: 110,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SkeletonBox(
                          width: 36,
                          height: 36,
                          radius: AppRadius.md,
                        ),
                        SizedBox(height: 10),
                        SkeletonBox(width: 44, height: 18),
                      ],
                    ),
                  ),
                  SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SkeletonBox(
                          width: 36,
                          height: 36,
                          radius: AppRadius.md,
                        ),
                        SizedBox(height: 10),
                        SkeletonBox(width: 44, height: 18),
                      ],
                    ),
                  ),
                  SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SkeletonBox(
                          width: 36,
                          height: 36,
                          radius: AppRadius.md,
                        ),
                        SizedBox(height: 10),
                        SkeletonBox(width: 44, height: 18),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SkeletonSectionHeader extends StatelessWidget {
  const _SkeletonSectionHeader({required this.width, this.trailingWidth});

  final double width;
  final double? trailingWidth;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const SkeletonBox(width: 34, height: 34, radius: AppRadius.md),
        const SizedBox(width: 10),
        SkeletonBox(width: width, height: 18),
        const Spacer(),
        if (trailingWidth != null)
          SkeletonBox(width: trailingWidth, height: 14),
      ],
    );
  }
}

class _AnnouncementCarouselSkeleton extends StatelessWidget {
  const _AnnouncementCarouselSkeleton();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 200,
      child: Row(
        children: [
          const Expanded(child: SkeletonAppCard(height: 180)),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Opacity(
              opacity: 0.72,
              child: SkeletonAppCard(
                height: 180,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    SkeletonBox(width: 88, height: 12),
                    SizedBox(height: 12),
                    SkeletonBox(width: 160, height: 18),
                    SizedBox(height: 8),
                    SkeletonBox(width: 132, height: 12),
                    SizedBox(height: 24),
                    SkeletonBox(width: 54, height: 8),
                    SizedBox(height: 16),
                    SkeletonBox(width: 92, height: 10),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ServiceProcessSkeletonCard extends StatelessWidget {
  const _ServiceProcessSkeletonCard({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SkeletonAppCard(
      height: height,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Row(
            children: [
              SkeletonBox(width: 56, height: 56, radius: 28),
              SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: 164, height: 18),
                    SizedBox(height: 6),
                    SkeletonBox(width: 108, height: 12),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: AppSpacing.md),
          SkeletonTimeline(rows: 1),
        ],
      ),
    );
  }
}

class _QuickAccessSkeletonGrid extends StatelessWidget {
  const _QuickAccessSkeletonGrid();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var row = 0; row < 3; row++) ...[
          Row(
            children: [
              Expanded(
                child: SkeletonAppCard(
                  height: 110,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      SkeletonBox(width: 44, height: 44, radius: AppRadius.sm),
                      Spacer(),
                      SkeletonBox(width: 92, height: 14),
                      SizedBox(height: 8),
                      SkeletonBox(width: 64, height: 12),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: SkeletonAppCard(
                  height: 110,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      SkeletonBox(width: 44, height: 44, radius: AppRadius.sm),
                      Spacer(),
                      SkeletonBox(width: 92, height: 14),
                      SizedBox(height: 8),
                      SkeletonBox(width: 64, height: 12),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (row != 2) const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}

const double _heroImageHeight = 420;
const double _heroStatsOverflow = 70;

class _UnitQuickAccessSection extends StatelessWidget {
  const _UnitQuickAccessSection({required this.actions});

  final List<HomeQuickAction> actions;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: const Icon(
                CupertinoIcons.square_grid_2x2_fill,
                size: 18,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Quick access',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        HomeQuickActionsRow(
          title: 'Quick access',
          icon: CupertinoIcons.square_grid_2x2_fill,
          showHeader: false,
          actions: actions,
        ),
      ],
    );
  }
}

class _UnitSpecificAnnouncementsSection extends StatefulWidget {
  const _UnitSpecificAnnouncementsSection({
    required this.announcements,
    required this.onOpen,
  });

  final List<BuildingAnnouncement> announcements;
  final void Function(String id) onOpen;

  @override
  State<_UnitSpecificAnnouncementsSection> createState() =>
      _UnitSpecificAnnouncementsSectionState();
}

class _UnitSpecificAnnouncementsSectionState
    extends State<_UnitSpecificAnnouncementsSection> {
  late final PageController _pageController;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.90);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Unit screen shows unit-specific announcements only.
    // Building-wide announcements are rendered on the resident/building home feed.
    final sorted = [...widget.announcements]
      ..sort((a, b) {
        if (a.pinned != b.pinned) {
          return a.pinned ? -1 : 1;
        }
        final aTime = DateTime.tryParse(a.startsAt ?? a.createdAt ?? '');
        final bTime = DateTime.tryParse(b.startsAt ?? b.createdAt ?? '');
        if (aTime != null && bTime != null) {
          return bTime.compareTo(aTime);
        }
        if (aTime != null) return -1;
        if (bTime != null) return 1;
        return 0;
      });
    final visible = sorted.take(3).toList();
    if (visible.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomeSectionHeader(
          title: 'Announcements',
          icon: CupertinoIcons.speaker_2_fill,
          onViewAll: () => context.push(RoutePaths.announcementsList),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 200,
          child: PageView.builder(
            controller: _pageController,
            itemCount: visible.length,
            onPageChanged: (index) => setState(() => _page = index),
            itemBuilder: (context, index) {
              return Padding(
                padding: EdgeInsets.only(
                  right: index == visible.length - 1 ? 0 : AppSpacing.sm,
                ),
                child: _UnitAnnouncementCard(
                  announcement: visible[index],
                  onTap: () => widget.onOpen(visible[index].id),
                ),
              );
            },
          ),
        ),
        if (visible.length > 1) ...[
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < visible.length; i++) ...[
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: i == _page ? 16 : 7,
                  height: 6,
                  decoration: BoxDecoration(
                    color: i == _page
                        ? AppColors.accent
                        : AppColors.accent.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                if (i < visible.length - 1) const SizedBox(width: 6),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _UnitAnnouncementCard extends StatelessWidget {
  const _UnitAnnouncementCard({
    required this.announcement,
    required this.onTap,
  });

  final BuildingAnnouncement announcement;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final preview = announcement.preview?.trim().isNotEmpty == true
        ? announcement.preview!.trim()
        : announcement.body.trim();
    final timeLabel = announcement.startsAt ?? announcement.createdAt;
    final isScheduled =
        announcement.startsAt != null &&
        DateTime.tryParse(announcement.startsAt!)?.isAfter(DateTime.now()) ==
            true;

    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: onTap,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 156),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: _announcementTypeColor(
              announcement.type,
            ).withValues(alpha: 0.5),
          ),
          boxShadow: null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    announcement.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.body.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                _AnnouncementStatusBadge(
                  label: isScheduled ? 'Scheduled' : 'Published',
                  color: isScheduled
                      ? AppColors.warning
                      : AppColors.textSecondary,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                AnnouncementTypeBadge(type: announcement.type),
                AnnouncementPriorityBadge(priority: announcement.priority),
                if (announcement.pinned)
                  const Icon(
                    CupertinoIcons.pin_fill,
                    size: 14,
                    color: AppColors.textSecondary,
                  ),
              ],
            ),
            if (preview.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                preview,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            if (timeLabel != null && timeLabel.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: isScheduled ? 'Scheduled ' : 'Posted ',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    TextSpan(
                      text: formatAnnouncementTime(timeLabel),
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AnnouncementStatusBadge extends StatelessWidget {
  const _AnnouncementStatusBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Text(
        label,
        style: AppTypography.caption.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

Color _announcementTypeColor(String? rawType) {
  final type = (rawType ?? '').trim().toLowerCase();
  return switch (type) {
    'maintenance' => const Color(0xFFF59E0B),
    'event' => const Color(0xFF10B981),
    'security' => const Color(0xFF3A8DFF),
    'emergency' => const Color(0xFFEF4444),
    'package' => const Color(0xFF8B5CF6),
    _ => const Color(0xFF64748B),
  };
}

List<Widget> _withVisibleSectionSpacing(List<Widget> sections) {
  final widgets = <Widget>[];
  for (var i = 0; i < sections.length; i++) {
    if (i > 0) {
      widgets.add(const SizedBox(height: 24));
    }
    widgets.add(sections[i]);
  }
  return widgets;
}

bool _hasVisibleServiceRequests(
  List<MaintenanceRequest> requests, {
  required String? unitNumber,
}) {
  final filtered = requests.where((request) {
    if (request.status == 'resolved' ||
        request.status == 'closed' ||
        request.status == 'cancelled') {
      return false;
    }
    if (request.visibility == 'building' ||
        (request.scope != 'unit' && request.unitId == null)) {
      return false;
    }
    if (unitNumber != null && unitNumber.isNotEmpty) {
      return request.unitNumber == unitNumber;
    }
    return request.scope == 'unit' || request.unitId != null;
  });
  return filtered.isNotEmpty;
}

class _OccupancyAccessBanner extends StatelessWidget {
  const _OccupancyAccessBanner({
    required this.startDate,
    required this.lifecycleStatus,
  });

  final String? startDate;
  final String? lifecycleStatus;

  @override
  Widget build(BuildContext context) {
    final isPending = lifecycleStatus == 'pending';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: CupertinoColors.systemYellow.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: CupertinoColors.systemYellow.withValues(alpha: 0.26),
        ),
      ),
      child: Text(
        isPending && startDate != null
            ? 'Access starts on $startDate.'
            : 'This occupancy is not operational yet, so building services are hidden.',
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 13,
          height: 1.35,
        ),
      ),
    );
  }
}

// `_StatColumn` removed — replaced by `_GlassStat` for liquid-glass stat chips.

class _GlassStat extends StatelessWidget {
  final String emoji;
  final IconData? icon;
  final String label;
  final String value;

  const _GlassStat({
    required this.emoji,
    this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null)
          Icon(icon, color: CupertinoColors.white, size: 32)
        else if (emoji.isNotEmpty)
          Text(emoji, style: const TextStyle(fontSize: 30)),
        const SizedBox(height: 12),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: CupertinoColors.white,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF5B8CFF),
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.5,
          ),
        ),
      ],
    );
  }
}

String _formatParkingLabel(Map<String, dynamic> unit) {
  const fallback = '—';

  final legacySlot = unit['parking_slot_number']?.toString();
  if (legacySlot != null && legacySlot.isNotEmpty) {
    return legacySlot;
  }

  final stalls = unit['parking_stalls'];
  if (stalls is Iterable && stalls.isNotEmpty) {
    final labels = <String>[];
    for (final stall in stalls) {
      if (stall is! Map) continue;
      final stallMap = Map<String, dynamic>.from(stall);
      final label =
          stallMap['stall_number']?.toString() ??
          stallMap['stall_label']?.toString() ??
          stallMap['label']?.toString() ??
          stallMap['stall_id']?.toString();
      if (label != null && label.isNotEmpty) {
        labels.add(label);
      }
    }
    if (labels.isNotEmpty) {
      return labels.join(', ');
    }
  }

  final parking = unit['parking']?.toString();
  if (parking != null && parking.isNotEmpty) {
    return parking;
  }

  final parkingSpot = unit['parking_spot']?.toString();
  if (parkingSpot != null && parkingSpot.isNotEmpty) {
    return parkingSpot;
  }

  return fallback;
}

String _formatLockerLabel(Map<String, dynamic> unit) {
  const fallback = '—';

  final lockers = unit['storage_lockers'];
  if (lockers is Iterable && lockers.isNotEmpty) {
    final labels = <String>[];
    for (final locker in lockers) {
      if (locker is! Map) continue;
      final lockerMap = Map<String, dynamic>.from(locker);
      final label =
          lockerMap['locker_number']?.toString() ??
          lockerMap['locker_label']?.toString() ??
          lockerMap['label']?.toString() ??
          lockerMap['locker_id']?.toString();
      if (label != null && label.isNotEmpty) {
        labels.add(label);
      }
    }
    if (labels.isNotEmpty) {
      return labels.join(', ');
    }
  }

  final legacyLocker = unit['locker_number']?.toString();
  if (legacyLocker != null && legacyLocker.isNotEmpty) {
    return legacyLocker;
  }

  return fallback;
}

List<HomeQuickAction> _myUnitQuickActions({
  required BuildContext context,
  required PropertyAccess access,
  required String? unitId,
}) {
  final actions = <HomeQuickAction>[];

  if (access.canCreateMaintenance) {
    actions.addAll([
      HomeQuickAction(
        label: 'Maintenance',
        subtitle: 'Report an issue in your unit',
        icon: FontAwesomeIcons.wrench,
        color: const Color(0xFFEB5757),
        onTap: () => context.push(RoutePaths.createMaintenance),
      ),
    ]);
  }

  if (access.canAccessMoveCenter) {
    actions.addAll([
      HomeQuickAction(
        label: 'Move in/out',
        subtitle: 'Plan your move timeline',
        icon: FontAwesomeIcons.truckMoving,
        color: const Color(0xFFF59E0B),
        onTap: () => context.push(RoutePaths.moves),
      ),
    ]);
  }

  if (access.shouldShowFinancialsShortcut) {
    actions.add(
      HomeQuickAction(
        label: 'Financials',
        subtitle: access.financialsShortcutEnabled
            ? 'Billing & property charges'
            : 'Coming soon',
        icon: FontAwesomeIcons.fileInvoiceDollar,
        color: const Color(0xFF0EA5E9),
        enabled: access.financialsShortcutEnabled,
        onTap: () => context.push(RoutePaths.billing),
      ),
    );
  }

  if (access.canAccessDocuments) {
    actions.add(
      HomeQuickAction(
        label: 'Documents',
        subtitle:
            access.canViewPropertyDocuments && access.canViewResidentDocuments
            ? 'Property & resident records'
            : access.canViewPropertyDocuments
            ? 'Property records'
            : 'Resident records',
        icon: FontAwesomeIcons.fileLines,
        color: const Color(0xFF6366F1),
        onTap: () => context.push(RoutePaths.verifications),
      ),
    );
  }

  if (unitId != null &&
      unitId.isNotEmpty &&
      (access.canManageProperty ||
          access.canManageHousehold ||
          access.isCurrentOccupant)) {
    actions.add(
      HomeQuickAction(
        label: 'Household',
        subtitle: 'People in your home',
        icon: FontAwesomeIcons.userPlus,
        color: const Color(0xFFEC4899),
        onTap: () => context.push('/units/$unitId/household'),
      ),
    );
  }

  return actions;
}

final _myUnitsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>(
  (ref) async {
    final auth = ref.watch(authProvider);
    if (!auth.isAuthenticated) return const [];
    debugPrint('Calling UnitsService.listMyUnits()');

    final service = ref.read(unitsServiceProvider);
    final result = await service.listMyUnits();

    debugPrint('UnitsService returned ${result.length} records');
    debugPrint('UnitsService payload: $result');

    return result;
  },
);
