import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'dart:ui';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../../../core/active_building_provider.dart';
import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/tab_shell_padding.dart';
import '../../../widgets/notification_badge_icon.dart';
import '../../../core/debug/trace_ui_error.dart';
import '../../auth/providers/auth_provider.dart';
import '../../notifications/providers/notifications_provider.dart';
import '../../theme_engine/domain/entities/building_theme.dart';
import '../../theme_engine/domain/logic/dynamic_image_resolver.dart';
import '../../theme_engine/presentation/providers/theme_engine_providers.dart';
import '../../buildings/providers/active_building_details_provider.dart';
import '../../weather/presentation/providers/building_weather_providers.dart';
import '../widgets/building_amenity_icons.dart';
import '../widgets/building_hero_foreground_image.dart';
import '../providers/home_providers.dart';
import '../utils/dashboard_navigation.dart';
import '../utils/home_announcement_selection.dart';
import '../widgets/home_quick_actions.dart';
import '../widgets/home_dashboard_content.dart';
import '../widgets/home_dashboard_announcements.dart';
import '../widgets/resident_home_adaptive_sections.dart';
import '../../auth/utils/active_context.dart';
import '../../auth/utils/property_access.dart';

String? _lastLoggedBuildingInfoLine;

const double _kFloatingAppBarContentHeight = 64.0;

final residentHomeScrolledProvider = StateProvider<bool>((ref) => false);

class _FloatingGlassAppBar extends StatelessWidget {
  final String title;
  final int unreadCount;
  final String initials;
  final bool showChevron;
  final VoidCallback onNotifications;
  final VoidCallback onProfile;
  final VoidCallback onBuildingSwitch;

  const _FloatingGlassAppBar({
    required this.title,
    required this.unreadCount,
    required this.initials,
    required this.showChevron,
    required this.onNotifications,
    required this.onProfile,
    required this.onBuildingSwitch,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18.0, sigmaY: 18.0),
            child: Container(
              height: _kFloatingAppBarContentHeight,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surface.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: AppColors.border.withValues(alpha: 0.5),
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0F000000),
                    blurRadius: 24,
                    offset: Offset(0, 8),
                    spreadRadius: -4,
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onBuildingSwitch,
                      child: SizedBox(
                        height: _kFloatingAppBarContentHeight,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.title.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ),
                              if (showChevron)
                                const SizedBox(width: AppSpacing.xs),
                              if (showChevron)
                                const Icon(
                                  CupertinoIcons.chevron_down,
                                  size: 18,
                                  color: AppColors.textPrimary,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        onPressed: onNotifications,
                        child: NotificationBadgeIcon(
                          icon: CupertinoIcons.bell,
                          badgeCount: unreadCount,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        onPressed: onProfile,
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: CupertinoColors.white.withValues(
                                alpha: 0.70,
                              ),
                            ),
                          ),
                          child: Center(
                            child: Text(
                              initials,
                              style: AppTypography.bodySm.copyWith(
                                color: CupertinoColors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ResidentHomeScreen extends ConsumerWidget {
  const ResidentHomeScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    final activeBuildingId = ref.read(activeBuildingIdProvider);
    if (activeBuildingId != null) {
      clearBuildingThemeCache(activeBuildingId);
    }
    ref.invalidate(residentDashboardProvider);
    ref.invalidate(unreadNotificationsCountProvider);
    ref.invalidate(buildingWeatherProvider);
    ref.invalidate(buildingThemeProvider);
    await ref.read(authProvider.notifier).refreshSession();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final session = auth.resident;
    final activeBuildingId = ref.watch(activeBuildingIdProvider);
    final hasActiveBuilding =
        activeBuildingId != null && activeBuildingId.isNotEmpty;
    final canLoadResidentData = auth.isAuthenticated && hasActiveBuilding;
    final dashboardAsync = canLoadResidentData
        ? ref.watch(residentDashboardProvider)
        : const AsyncValue.loading();
    final activeBuilding = session?.residentBuildings
        .where((b) => b.id == activeBuildingId)
        .firstOrNull;
    final activeContext = ActiveContext.current(
      session,
      buildingIdOverride: activeBuildingId,
    );
    final activeOccupancy = activeContext.activeOccupancy;
    final buildingName =
        activeBuilding?.name ??
        activeOccupancy?.buildingName ??
        session?.residentBuildings.firstOrNull?.name ??
        'Your building';
    final buildingAmenities = <String>[
      ...?activeBuilding?.amenities,
      ...?activeOccupancy?.buildingAmenities,
    ].where((amenity) => amenity.trim().isNotEmpty).toSet().toList();

    final activeBuildingDetails = canLoadResidentData
        ? ref.watch(activeBuildingDetailsProvider).valueOrNull
        : null;
    final weatherAsync = canLoadResidentData
        ? ref.watch(buildingWeatherProvider)
        : const AsyncValue.loading();
    final themeAsync = canLoadResidentData
        ? ref.watch(buildingThemeProvider)
        : const AsyncValue.loading();
    final themeForRender = themeAsync.isLoading ? null : themeAsync.valueOrNull;
    final visualContext = ref.watch(currentVisualContextProvider);

    final addressDisplay = _formatBuildingAddress(
      activeBuildingDetails: activeBuildingDetails,
      building: activeBuilding,
      occupancy: activeOccupancy,
    );
    final heroPalette = _heroPalette(visualContext);

    if (kDebugMode) {
      final line =
          '[BuildingInfo] id=${activeBuildingId ?? '-'} name="$buildingName"';
      if (line != _lastLoggedBuildingInfoLine) {
        debugPrint(line);
        _lastLoggedBuildingInfoLine = line;
      }
    }

    void navigate(String path) => navigateResidentDeepLink(context, path);

    final propertyAccess = PropertyAccess.fromSession(
      session: session,
      buildingId: activeBuildingId,
    );

    final unreadCount = canLoadResidentData
        ? dashboardAsync.valueOrNull?.metrics.unreadNotifications ??
              ref.watch(unreadNotificationsCountProvider).value ??
              0
        : 0;

    final userInitials = () {
      final name = session?.user.name ?? '';
      final parts = name.trim().split(RegExp(r"\s+"));
      if (parts.isEmpty || parts.first.isEmpty) return '?';
      if (parts.length == 1) return parts.first[0].toUpperCase();
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }();

    // compute first name / greeting to show when the page is not scrolled
    final firstName = (() {
      final name = session?.user.name ?? '';
      final parts = name.trim().split(RegExp(r"\s+"));
      if (parts.isEmpty) return null;
      return parts.first;
    })();

    final greetingText = (() {
      final h = DateTime.now().hour;
      final phrase = h < 12
          ? 'Good morning'
          : (h < 18 ? 'Good afternoon' : 'Good evening');
      if (firstName != null && firstName.isNotEmpty) {
        return '$phrase, $firstName';
      }
      return phrase;
    })();

    void showBuildingSwitchSheet() {
      final options = <Map<String, String>>[];
      for (final b in session!.residentBuildings) {
        if (b.id.isEmpty) continue;
        options.add({
          'id': b.id,
          'name': b.name,
          'subtitle': 'Membership: ${b.membershipStatus}',
        });
      }
      for (final o in session.occupancies) {
        final id = o.buildingId;
        if (id == null || id.isEmpty) continue;
        if (options.any((e) => e['id'] == id)) continue;
        options.add({
          'id': id,
          'name': o.buildingName ?? 'Building',
          'subtitle': 'Unit ${o.unitNumber ?? '-'}',
        });
      }

      final screenHeight = MediaQuery.sizeOf(context).height;
      final topSafeArea = MediaQuery.paddingOf(context).top;

      showCupertinoModalPopup<void>(
        context: context,
        builder: (context) => Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            width: double.infinity,
            margin: EdgeInsets.zero,
            constraints: BoxConstraints(
              maxHeight: screenHeight - topSafeArea - AppSpacing.md,
            ),
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppRadius.lg + 8),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Switch building',
                          style: AppTypography.title.copyWith(
                            fontWeight: FontWeight.w700,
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
                          size: 24,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (options.isEmpty)
                    Text(
                      'No other buildings available.',
                      style: AppTypography.body.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    )
                  else
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            for (final opt in options)
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.sm,
                                ),
                                child: GestureDetector(
                                  onTap: () {
                                    ref
                                            .read(
                                              selectedActiveBuildingIdProvider
                                                  .notifier,
                                            )
                                            .state =
                                        opt['id'];
                                    Navigator.of(context).pop();
                                  },
                                  child: Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(
                                      AppSpacing.md,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.surface,
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.md,
                                      ),
                                      border: Border.all(
                                        color: AppColors.border,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                opt['name'] ?? '',
                                                style: AppTypography.body
                                                    .copyWith(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                opt['subtitle'] ?? '',
                                                style: AppTypography.bodySm
                                                    .copyWith(
                                                      color: AppColors
                                                          .textSecondary,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final topSafeArea = MediaQuery.paddingOf(context).top;
    final appBarTotalHeight = topSafeArea + _kFloatingAppBarContentHeight;

    final Widget mainChild = (() {
      if (auth.isPendingApproval) {
        return const SafeArea(
          child: EmptyState(
            title: 'Pending approval',
            message:
                'Your residency request is pending approval. We will notify you when it is reviewed.',
            icon: CupertinoIcons.clock,
          ),
        );
      }

      if (session == null ||
          (session.residentBuildings.isEmpty && session.occupancies.isEmpty)) {
        return SafeArea(
          child: EmptyState(
            title: 'No buildings yet',
            message: 'Join a building with a QR code or invite link.',
            icon: FontAwesomeIcons.building,
            actionLabel: 'Join building',
            onAction: () => context.push(RoutePaths.joinBuilding),
          ),
        );
      }

      if (!canLoadResidentData) {
        return const SafeArea(child: HomeDashboardSkeleton());
      }

      return NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification.metrics.axis == Axis.vertical) {
            final scrolled = notification.metrics.pixels > 8.0;
            ref.read(residentHomeScrolledProvider.notifier).state = scrolled;
          }
          return false;
        },
        child: CustomScrollView(
          key: const PageStorageKey('resident_home'),
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            CupertinoSliverRefreshControl(onRefresh: () => _refresh(ref)),
            // spacer so the first content appears below the floating app bar
            SliverToBoxAdapter(child: SizedBox(height: appBarTotalHeight)),
            // Building information card (restored)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  0,
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(color: AppColors.border, width: 1),
                  ),
                  constraints: const BoxConstraints(minHeight: 200),
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.centerRight,
                    children: [
                      Positioned.fill(
                        child: IgnorePointer(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: 0.74,
                              heightFactor: 1,
                              child: ClipRRect(
                                borderRadius: BorderRadius.horizontal(
                                  left: Radius.circular(AppRadius.lg),
                                  right: Radius.circular(AppRadius.md),
                                ),
                                child: BackdropFilter(
                                  filter: ImageFilter.blur(
                                    sigmaX: 14,
                                    sigmaY: 14,
                                  ),
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.centerLeft,
                                        end: Alignment.centerRight,
                                        colors: [
                                          heroPalette.blurStart,
                                          heroPalette.blurMid,
                                          heroPalette.blurEnd,
                                        ],
                                        stops: const [0.0, 0.72, 1.0],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadius.lg),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.asset(
                                  _heroWeatherBackgroundAsset(visualContext),
                                  key: ValueKey(
                                    '${visualContext.weather.name}-${visualContext.time.name}',
                                  ),
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(
                                      color: const Color(0xFFBDC1CC),
                                    );
                                  },
                                ),
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        heroPalette.overlayStart,
                                        heroPalette.overlayEnd,
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          AppSpacing.lg,
                          AppSpacing.lg + 136,
                          AppSpacing.lg,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: GestureDetector(
                                    onTap: showBuildingSwitchSheet,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Flexible(
                                          child: Text(
                                            buildingName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTypography.headline
                                                .copyWith(
                                                  color: heroPalette.primary,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.xs),
                                        Icon(
                                          CupertinoIcons.chevron_down,
                                          size: 18,
                                          color: heroPalette.primary,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            if (addressDisplay.line1.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.xs,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      addressDisplay.line1,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.body.copyWith(
                                        color: heroPalette.primary,
                                        height: 1.4,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    if (addressDisplay.line2 != null &&
                                        addressDisplay.line2!.isNotEmpty)
                                      Text(
                                        addressDisplay.line2!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.bodySm.copyWith(
                                          color: heroPalette.primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            const SizedBox(height: AppSpacing.md),
                            weatherAsync.when(
                              loading: () => const CupertinoActivityIndicator(),
                              error: (error, stackTrace) {
                                log401UiTrace(
                                  'ResidentHomeScreen.weather',
                                  error,
                                  stackTrace: stackTrace,
                                );
                                return _WeatherUnavailableBlock(
                                  heroPalette: heroPalette,
                                );
                              },
                              data: (weather) {
                                if (weather == null) {
                                  return _WeatherUnavailableBlock(
                                    heroPalette: heroPalette,
                                  );
                                }

                                // Derive day/night from sunrise/sunset when possible, fallback to provider's flag
                                final derivedIsDay = (() {
                                  try {
                                    if (weather.sunrise != null &&
                                        weather.sunset != null) {
                                      // Match HH:MM with optional AM/PM (e.g. "6:12 AM", "18:12", "6:12PM")
                                      final re = RegExp(
                                        r"(\d{1,2}):(\d{2})(?:\s*([AaPp][Mm]))?",
                                      );
                                      final sm = re.firstMatch(
                                        weather.sunrise!,
                                      );
                                      final em = re.firstMatch(weather.sunset!);
                                      if (sm != null && em != null) {
                                        int parseHour(Match m) {
                                          var h = int.parse(m.group(1)!);
                                          final ampm = m.group(3);
                                          if (ampm != null) {
                                            final a = ampm.toLowerCase();
                                            if (a == 'pm' && h < 12) h += 12;
                                            if (a == 'am' && h == 12) h = 0;
                                          }
                                          return h;
                                        }

                                        final now = DateTime.now();
                                        final sunriseHour = parseHour(sm);
                                        final sunriseMinute = int.parse(
                                          sm.group(2)!,
                                        );
                                        final sunsetHour = parseHour(em);
                                        final sunsetMinute = int.parse(
                                          em.group(2)!,
                                        );

                                        final sunriseDt = DateTime(
                                          now.year,
                                          now.month,
                                          now.day,
                                          sunriseHour,
                                          sunriseMinute,
                                        );
                                        final sunsetDt = DateTime(
                                          now.year,
                                          now.month,
                                          now.day,
                                          sunsetHour,
                                          sunsetMinute,
                                        );

                                        if (sunriseDt.isBefore(sunsetDt)) {
                                          return now.isAfter(sunriseDt) &&
                                              now.isBefore(sunsetDt);
                                        }
                                        return now.isAfter(sunriseDt) ||
                                            now.isBefore(sunsetDt);
                                      }
                                    }
                                  } catch (_) {}
                                  return weather.isDay;
                                })();

                                final conditionLabel = _weatherConditionLabel(
                                  weather.condition,
                                  derivedIsDay: derivedIsDay,
                                );

                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      conditionLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.body.copyWith(
                                        color: heroPalette.primary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    if (weather.temperatureC != null) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        '${weather.temperatureC!.round()}°',
                                        style: AppTypography.headline.copyWith(
                                          color: heroPalette.primary,
                                          fontSize: 28,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      // image overlay (separate layer, no top/bottom padding)
                      Align(
                        alignment: Alignment.bottomRight,
                        child: IgnorePointer(
                          child: Padding(
                            padding: const EdgeInsets.only(right: 0, bottom: 0),
                            child: Transform.translate(
                              offset: const Offset(28, 12),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.lg,
                                ),
                                child: SizedBox(
                                  width: 292,
                                  height: 214,
                                  child: Builder(
                                    builder: (context) {
                                      final condition = _themeCondition(
                                        visualContext,
                                      );
                                      final selection = themeForRender == null
                                          ? null
                                          : selectThemeImage(
                                              themeForRender,
                                              condition: condition,
                                            );
                                      final imageUrl = selection?.url;
                                      if (kDebugMode &&
                                          themeForRender != null) {
                                        _logForegroundSelection(
                                          activeBuildingId,
                                          condition,
                                          selection,
                                        );
                                      }
                                      return BuildingHeroForegroundImage(
                                        imageUrl: imageUrl,
                                        buildingId: activeBuildingId,
                                        assetKey: selection?.assetKey,
                                        fit: BoxFit.contain,
                                        alignment: Alignment.center,
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (buildingAmenities.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.md,
                    0,
                  ),
                  child: Center(
                    child: BuildingAmenityIconsRow(
                      amenityIds: buildingAmenities,
                      showLabels: false,
                    ),
                  ),
                ),
              ),
            SliverToBoxAdapter(
              child: Padding(
                padding: TabShellPadding.scroll(
                  context,
                  base: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.xxl,
                  ),
                ),
                child: dashboardAsync.when(
                  loading: () => const HomeDashboardSkeleton(),
                  error: (error, stackTrace) {
                    log401UiTrace(
                      'ResidentHomeScreen.dashboard',
                      error,
                      stackTrace: stackTrace,
                    );
                    return ErrorState(
                      message: 'Unable to load your dashboard right now.',
                      onRetry: () => ref.invalidate(residentDashboardProvider),
                    );
                  },
                  data: (dashboard) {
                    final residentAnnouncementsAsync = ref.watch(
                      residentAnnouncementsProvider,
                    );
                    final unitScopedAnnouncementIds =
                        residentAnnouncementsAsync.asData?.value
                            .where(
                              (announcement) =>
                                  !announcement.allUnits &&
                                  announcement.unitIds.isNotEmpty,
                            )
                            .map((announcement) => announcement.id)
                            .toSet() ??
                        const <String>{};
                    final announcementPreview = dashboard
                        .sections
                        .announcements
                        .preview
                        .where(
                          (row) => !unitScopedAnnouncementIds.contains(row.id),
                        )
                        .toList();

                    final quickActions = _homeQuickActions(
                      navigate: navigate,
                      access: propertyAccess,
                    );
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (featuredAnnouncementRows(
                          announcementPreview,
                        ).isNotEmpty) ...[
                          HomeBuildingAnnouncements(
                            preview: announcementPreview,
                            onOpen: navigate,
                          ),
                          const SizedBox(height: AppSpacing.xl),
                        ],
                        ResidentHomeAdaptiveSections(
                          buildingName: buildingName,
                          dashboard: dashboard,
                          navigate: navigate,
                          quickActions: quickActions,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      );
    })();

    return CupertinoPageScaffold(
      backgroundColor: AppColors.background,
      child: Stack(
        children: [
          Positioned.fill(child: mainChild),
          // Floating glass app bar overlayed above the content
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Builder(
              builder: (context) {
                final scrolled = ref.watch(residentHomeScrolledProvider);
                final appBarTitle = scrolled ? buildingName : greetingText;
                return _FloatingGlassAppBar(
                  title: appBarTitle,
                  unreadCount: unreadCount,
                  initials: userInitials,
                  showChevron: scrolled,
                  onNotifications: () => context.push(RoutePaths.notifications),
                  onProfile: () => context.push(RoutePaths.profile),
                  onBuildingSwitch: showBuildingSwitchSheet,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

String _themeCondition(ThemeVisualContext context) {
  return switch (context.weather) {
    ThemeWeatherState.rain => 'rain',
    ThemeWeatherState.snow => 'snow',
    ThemeWeatherState.fog => 'fog',
    ThemeWeatherState.clear ||
    ThemeWeatherState.cloudy => switch (context.time) {
      ThemeTimeState.day => 'day',
      ThemeTimeState.sunset => 'sunset',
      ThemeTimeState.night => 'night',
    },
  };
}

void _logForegroundSelection(
  String? buildingId,
  String condition,
  ThemeImageSelection? selection,
) {
  if (!kDebugMode) return;
  final uri = selection == null ? null : Uri.tryParse(selection.url);
  debugPrint(
    '[THEME_DIAGNOSTIC] building=${buildingId ?? '-'} '
    'condition=$condition '
    'foreground=${selection?.assetKey ?? 'none'} '
    'scheme=${uri?.scheme ?? '-'} host=${uri?.host ?? '-'} '
    'pathExtension=${_urlPathExtension(uri) ?? '-'}',
  );
}

String? _urlPathExtension(Uri? uri) {
  if (uri == null || uri.pathSegments.isEmpty) return null;
  final filename = uri.pathSegments.last;
  final dot = filename.lastIndexOf('.');
  return dot >= 0 && dot < filename.length - 1
      ? filename.substring(dot + 1)
      : null;
}

String _heroWeatherBackgroundAsset(ThemeVisualContext context) {
  return switch (context.weather) {
    ThemeWeatherState.rain => switch (context.time) {
      ThemeTimeState.night => 'lib/features/assets/weather/rain-night.png',
      _ => 'lib/features/assets/weather/rain-day.png',
    },
    ThemeWeatherState.snow => switch (context.time) {
      ThemeTimeState.night => 'lib/features/assets/weather/snow-night.png',
      _ => 'lib/features/assets/weather/snow-day.png',
    },
    ThemeWeatherState.fog => switch (context.time) {
      ThemeTimeState.night => 'lib/features/assets/weather/fog-night.png',
      _ => 'lib/features/assets/weather/fog-day.png',
    },
    ThemeWeatherState.cloudy => switch (context.time) {
      ThemeTimeState.night => 'lib/features/assets/weather/cloudy-night.png',
      ThemeTimeState.sunset => 'lib/features/assets/weather/cloudy-sunset.png',
      ThemeTimeState.day => 'lib/features/assets/weather/cloudy-day.png',
    },
    ThemeWeatherState.clear => switch (context.time) {
      ThemeTimeState.night => 'lib/features/assets/weather/night.png',
      ThemeTimeState.sunset => 'lib/features/assets/weather/sunset.png',
      ThemeTimeState.day => 'lib/features/assets/weather/sunny-day.png',
    },
  };
}

class _HeroPalette {
  const _HeroPalette({
    required this.primary,
    required this.secondary,
    required this.overlayStart,
    required this.overlayEnd,
    required this.blurStart,
    required this.blurMid,
    required this.blurEnd,
  });

  final Color primary;
  final Color secondary;
  final Color overlayStart;
  final Color overlayEnd;
  final Color blurStart;
  final Color blurMid;
  final Color blurEnd;
}

_HeroPalette _heroPalette(ThemeVisualContext context) {
  final isLightBackground = switch (context.weather) {
    ThemeWeatherState.clear ||
    ThemeWeatherState.cloudy ||
    ThemeWeatherState.snow ||
    ThemeWeatherState.fog => context.time == ThemeTimeState.day,
    ThemeWeatherState.rain => false,
  };

  if (isLightBackground) {
    return _HeroPalette(
      primary: const Color(0xFF111318),
      secondary: const Color(0xFF111318),
      overlayStart: CupertinoColors.white.withValues(alpha: 0.05),
      overlayEnd: CupertinoColors.white.withValues(alpha: 0.18),
      blurStart: CupertinoColors.white.withValues(alpha: 0.42),
      blurMid: CupertinoColors.white.withValues(alpha: 0.24),
      blurEnd: CupertinoColors.white.withValues(alpha: 0.04),
    );
  }

  return _HeroPalette(
    primary: CupertinoColors.white,
    secondary: CupertinoColors.white.withValues(alpha: 0.84),
    overlayStart: CupertinoColors.black.withValues(alpha: 0.04),
    overlayEnd: CupertinoColors.black.withValues(alpha: 0.20),
    blurStart: CupertinoColors.black.withValues(alpha: 0.26),
    blurMid: CupertinoColors.black.withValues(alpha: 0.14),
    blurEnd: CupertinoColors.black.withValues(alpha: 0.02),
  );
}

String _weatherConditionLabel(String? condition, {required bool derivedIsDay}) {
  final raw = condition?.trim();
  if (raw != null && raw.isNotEmpty) {
    return raw
        .replaceAll(RegExp(r'\s+'), ' ')
        .split(' ')
        .map((word) {
          if (word.isEmpty) return word;
          return word[0].toUpperCase() + word.substring(1).toLowerCase();
        })
        .join(' ');
  }

  return derivedIsDay ? 'Sunny' : 'Clear night';
}

class _WeatherUnavailableBlock extends StatelessWidget {
  const _WeatherUnavailableBlock({required this.heroPalette});

  final _HeroPalette heroPalette;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Weather unavailable',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.body.copyWith(
            color: heroPalette.secondary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '--°',
          style: AppTypography.headline.copyWith(
            color: heroPalette.primary,
            fontSize: 28,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

List<HomeQuickAction> _homeQuickActions({
  required void Function(String path) navigate,
  required PropertyAccess access,
}) {
  final actions = <HomeQuickAction>[];

  if (access.canCreateMaintenance) {
    actions.add(
      HomeQuickAction(
        label: 'Report issue',
        subtitle: 'Maintenance request',
        icon: FontAwesomeIcons.wrench,
        color: const Color(0xFFEB5757),
        onTap: () => navigate(RoutePaths.createMaintenance),
      ),
    );
  }

  if (access.canUseVisitorParking) {
    actions.add(
      HomeQuickAction(
        label: 'Visitor parking',
        subtitle: 'Register guest vehicle',
        icon: FontAwesomeIcons.car,
        color: const Color(0xFF42B883),
        onTap: () => navigate(RoutePaths.visitorParking),
      ),
    );
  }

  if (access.canReserveAmenities) {
    actions.add(
      HomeQuickAction(
        label: 'Book amenity',
        subtitle: 'Reserve building spaces',
        icon: FontAwesomeIcons.doorClosed,
        color: const Color(0xFF9B7CFF),
        onTap: () => navigate(RoutePaths.amenities),
      ),
    );
  }

  if (access.canUseBuildingServices) {
    actions.add(
      HomeQuickAction(
        label: 'Lost & Found',
        subtitle: 'Report or claim items',
        icon: FontAwesomeIcons.magnifyingGlass,
        color: const Color(0xFFF97316),
        onTap: () => navigate(RoutePaths.lostFound),
      ),
    );
  }

  if (access.canUseGuestSuite) {
    actions.add(
      HomeQuickAction(
        label: 'Guest suite',
        subtitle: 'Reserve a stay',
        icon: FontAwesomeIcons.bed,
        color: const Color(0xFF2E6BFF),
        onTap: () => navigate(RoutePaths.guestSuites),
      ),
    );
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
        onTap: () => navigate(RoutePaths.billing),
      ),
    );
  }

  return actions;
}

({String line1, String? line2}) _formatBuildingAddress({
  required Map<String, dynamic>? activeBuildingDetails,
  required dynamic building,
  required dynamic occupancy,
}) {
  String? pickString(List<String> keys, Map<String, dynamic>? source) {
    if (source == null) return null;
    for (final key in keys) {
      final value = source[key];
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
    }
    return null;
  }

  String normalize(String value) {
    return value
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'\s*,\s*'), ', ')
        .trim();
  }

  final parts = <String>[];

  final details = activeBuildingDetails;
  if (details != null) {
    final fullAddress = pickString([
      'full_address',
      'formatted_address',
      'display_address',
    ], details);
    if (fullAddress != null) {
      final normalized = normalize(fullAddress);
      return (line1: normalized, line2: null);
    }

    final addressMap = details['address'];
    if (addressMap is Map<String, dynamic>) {
      final streetParts = [
        pickString([
          'street_address',
          'address_line_1',
          'line1',
          'street',
        ], addressMap),
        pickString(['address_line_2', 'line2', 'suite', 'unit'], addressMap),
      ].whereType<String>().toList();
      if (streetParts.isNotEmpty) {
        parts.addAll(streetParts);
      }
      final city = pickString(['city', 'locality'], addressMap);
      final region = pickString(['province', 'region', 'state'], addressMap);
      final postal = pickString([
        'postal_code',
        'postalCode',
        'postcode',
        'zip',
        'zip_code',
      ], addressMap);
      final secondLine = [city, region, postal].whereType<String>().join(', ');
      if (parts.isEmpty && secondLine.isNotEmpty) {
        parts.add(secondLine);
      } else if (secondLine.isNotEmpty) {
        return (
          line1: normalize(parts.join(' ')),
          line2: normalize(secondLine),
        );
      }
    }

    final detailAddress = pickString([
      'address_line_1',
      'street_address',
      'address',
    ], details);
    if (detailAddress != null) {
      parts.add(detailAddress);
    }
  }

  final buildingAddress = () {
    final value = building?.address?.toString().trim();
    if (value != null && value.isNotEmpty) return value;
    final occupancyAddress = occupancy?.buildingAddress?.toString().trim();
    if (occupancyAddress != null && occupancyAddress.isNotEmpty) {
      return occupancyAddress;
    }
    return null;
  }();
  if (buildingAddress != null) parts.add(buildingAddress);

  final uniqueParts = <String>[];
  for (final part in parts) {
    final normalized = normalize(part);
    if (normalized.isEmpty) continue;
    if (uniqueParts.any(
      (existing) => existing.toLowerCase() == normalized.toLowerCase(),
    )) {
      continue;
    }
    uniqueParts.add(normalized);
  }

  if (uniqueParts.isEmpty) {
    return (line1: '-', line2: null);
  }

  if (uniqueParts.length == 1) {
    return (line1: uniqueParts.first, line2: null);
  }

  return (line1: uniqueParts.first, line2: uniqueParts.skip(1).join(', '));
}
