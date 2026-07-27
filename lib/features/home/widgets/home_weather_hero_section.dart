import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/active_building_provider.dart';
import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../../../core/debug/trace_ui_error.dart';
import '../../../widgets/app_shimmer.dart';
import '../../../widgets/notification_badge_icon.dart';
import '../../../widgets/skeleton_loader.dart';
import '../../buildings/services/buildings_service.dart';
import '../../onboarding/models/resident_session.dart';
import '../../theme_engine/domain/entities/building_theme.dart';
import '../../theme_engine/domain/logic/dynamic_image_resolver.dart';
import '../../theme_engine/presentation/widgets/building_hero_widget.dart';
import '../../weather/domain/entities/building_weather.dart';
import '../widgets/building_amenity_icons.dart';

class HomeWeatherHeroSection extends StatelessWidget {
  const HomeWeatherHeroSection({
    super.key,
    this.theme,
    required this.visualContext,
  });

  final BuildingTheme? theme;
  final ThemeVisualContext visualContext;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final imageUrl = theme == null
        ? null
        : resolveThemeImage(theme!, visualContext);
    final transitionKey = theme == null
        ? 'no-theme-${visualContext.weather.name}-${visualContext.time.name}'
        : '${theme!.id}-${visualContext.weather.name}-${visualContext.time.name}';

    return SizedBox(
      width: screenWidth,
      height: BuildingHeroWidget.defaultFullBleedHeight,
      child: _HeroBackgroundImage(
        imageUrl: imageUrl,
        transitionKey: transitionKey,
      ),
    );
  }
}

class HomeWeatherHeroContent extends ConsumerWidget {
  const HomeWeatherHeroContent({
    super.key,
    required this.userName,
    required this.buildingName,
    this.theme,
    required this.visualContext,
    required this.activeBuildingId,
    this.residentBuildings = const [],
    this.occupancies = const [],
    this.buildingAmenities = const [],
    required this.unreadCount,
    required this.weatherAsync,
  });

  final String userName;
  final String buildingName;
  final BuildingTheme? theme;
  final ThemeVisualContext visualContext;
  final String? activeBuildingId;
  final List<ResidentBuilding> residentBuildings;
  final List<UnitOccupancy> occupancies;
  final List<String> buildingAmenities;
  final int unreadCount;
  final AsyncValue<BuildingWeather?> weatherAsync;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topInset = MediaQuery.paddingOf(context).top;
    final activeBuilding = residentBuildings
        .where((b) => b.id == activeBuildingId)
        .firstOrNull;
    final activeOccupancy = occupancies
        .where((o) => o.buildingId == activeBuildingId)
        .firstOrNull;
    final weatherBackgroundAsset = _weatherBackgroundAsset(visualContext);

    if (kDebugMode) {
      debugPrint(
        '[HomeWeatherHero] buildingId=${activeBuildingId ?? '-'} '
        'weatherState=${weatherAsync.isLoading
            ? 'loading'
            : weatherAsync.hasError
            ? 'error'
            : weatherAsync.hasValue
            ? 'data'
            : 'unknown'} '
        'buildingName=$buildingName',
      );
      weatherAsync.whenOrNull(
        loading: () => debugPrint('[HomeWeatherHero] weather fetch loading'),
        error: (error, stackTrace) =>
            debugPrint('[HomeWeatherHero] weather fetch error: $error'),
        data: (weather) => debugPrint(
          '[HomeWeatherHero] weather payload: ${weather == null ? 'null' : 'available'}',
        ),
      );
    }

    return SafeArea(
      top: false,
      bottom: false,
      left: false,
      right: false,
      minimum: EdgeInsets.zero,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          topInset + AppSpacing.md,
          AppSpacing.md,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                _HeroToolbarGlass(
                  buildingName: buildingName,
                  onInfoPressed: () => _showBuildingInfoSheet(
                    context,
                    ref: ref,
                    buildingId: activeBuildingId,
                    name: buildingName,
                    building: activeBuilding,
                    occupancy: activeOccupancy,
                    amenities: buildingAmenities,
                  ),
                  onSwitchPressed: () => _showBuildingSwitchSheet(
                    context,
                    ref,
                    activeBuildingId: activeBuildingId,
                    residentBuildings: residentBuildings,
                    occupancies: occupancies,
                  ),
                ),
                const Spacer(),
                const SizedBox(width: 8),
                _HeroUserGlass(userName: userName, unreadCount: unreadCount),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            weatherAsync.when(
              loading: () => const _WeatherBlockPlaceholder(),
              error: (_, stackTrace) => const SizedBox.shrink(),
              data: (weather) => weather != null
                  ? _WeatherBlock(
                      weather: weather,
                      backgroundAssetPath: weatherBackgroundAsset,
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }

  void _showBuildingInfoSheet(
    BuildContext context, {
    required WidgetRef ref,
    required String? buildingId,
    required String name,
    required ResidentBuilding? building,
    required UnitOccupancy? occupancy,
    required List<String> amenities,
  }) {
    final address =
        building?.address ?? occupancy?.buildingAddress ?? 'Not available';
    final floors =
        (building?.floors ?? occupancy?.buildingFloors)?.toString() ??
        'Not available';
    final totalUnits =
        (building?.totalUnits ?? occupancy?.buildingTotalUnits)?.toString() ??
        'Not available';
    final bylawsLink =
        building?.buildingLawsLink ??
        occupancy?.buildingLawsLink ??
        'Not available';

    final detailsAsync = Future.microtask(() async {
      if (buildingId == null || buildingId.isEmpty) return <String, dynamic>{};
      try {
        final service = ref.read(buildingsServiceProvider);
        return await service.fetchBuildingDetails(
              buildingId,
              buildingName: name,
            ) ??
            <String, dynamic>{};
      } catch (error, stackTrace) {
        log401UiTrace(
          'HomeWeatherHeroSection.buildingInfo',
          error,
          stackTrace: stackTrace,
        );
        return <String, dynamic>{};
      }
    });

    showCupertinoModalPopup<void>(
      context: context,
      builder: (context) => FutureBuilder<Map<String, dynamic>>(
        future: detailsAsync,
        builder: (context, snapshot) {
          final snapshotError = snapshot.error;
          if (snapshotError != null) {
            log401UiTrace(
              'HomeWeatherHeroSection.buildingInfo.future',
              snapshotError,
              stackTrace: snapshot.stackTrace,
            );
          }
          final details = snapshot.data ?? const <String, dynamic>{};
          final resolvedAddress =
              _extractString(details, const [
                'address',
                'full_address',
                'street_address',
              ]) ??
              address;
          final resolvedFloors =
              _extractInt(details, const [
                'floors',
                'floor_count',
              ])?.toString() ??
              floors;
          final resolvedTotalUnits =
              _extractInt(details, const [
                'total_units',
                'units_count',
              ])?.toString() ??
              totalUnits;
          final resolvedLaws =
              _extractString(details, const [
                'building_laws_link',
                'bylaws_link',
                'rules_link',
                'building_laws_url',
                'bylaws_url',
              ]) ??
              bylawsLink;

          return _BottomSheetContainer(
            title: 'Building info',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _InfoRow(
                  icon: CupertinoIcons.building_2_fill,
                  label: 'Name',
                  value: name,
                ),
                _InfoRow(
                  icon: CupertinoIcons.location_solid,
                  label: 'Address',
                  value: resolvedAddress,
                ),
                _InfoRow(
                  icon: CupertinoIcons.square_stack_3d_up_fill,
                  label: 'Floors',
                  value: resolvedFloors,
                ),
                _InfoRow(
                  icon: CupertinoIcons.house_fill,
                  label: 'Total units',
                  value: resolvedTotalUnits,
                ),
                _InfoRow(
                  icon: CupertinoIcons.doc_text_fill,
                  label: 'Building laws link',
                  value: resolvedLaws,
                ),
                if (amenities.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Amenities',
                    style: AppTypography.body.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  BuildingAmenityIconsRow(
                    amenityIds: amenities,
                    showLabels: true,
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  String? _extractString(Map<String, dynamic> map, List<String> keys) {
    for (final key in keys) {
      final value = map[key];
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
    }
    final addressMap = map['address'];
    if (addressMap is Map<String, dynamic>) {
      final formatted = addressMap['formatted'];
      if (formatted is String && formatted.trim().isNotEmpty) {
        return formatted.trim();
      }
      final line1 = addressMap['line_1'];
      if (line1 is String && line1.trim().isNotEmpty) {
        return line1.trim();
      }
    }
    return null;
  }

  int? _extractInt(Map<String, dynamic> map, List<String> keys) {
    for (final key in keys) {
      final value = map[key];
      if (value is num) return value.toInt();
      if (value is String) {
        final parsed = int.tryParse(value);
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  void _showBuildingSwitchSheet(
    BuildContext context,
    WidgetRef ref, {
    required String? activeBuildingId,
    required List<ResidentBuilding> residentBuildings,
    required List<UnitOccupancy> occupancies,
  }) {
    final options = _collectBuildingOptions(residentBuildings, occupancies);

    showCupertinoModalPopup<void>(
      context: context,
      builder: (context) => _BottomSheetContainer(
        title: 'Switch building',
        child: options.isEmpty
            ? Text(
                'No other buildings available.',
                style: AppTypography.body.copyWith(
                  color: AppColors.textSecondary,
                ),
              )
            : Column(
                children: [
                  for (final option in options)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: GestureDetector(
                        onTap: () {
                          ref
                              .read(selectedActiveBuildingIdProvider.notifier)
                              .state = option
                              .id;
                          Navigator.of(context).pop();
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: option.id == activeBuildingId
                                ? const Color(0xFFEAF1FF)
                                : CupertinoColors.white,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            border: Border.all(
                              color: option.id == activeBuildingId
                                  ? const Color(0xFF2E6BFF)
                                  : const Color(0xFFE8ECF2),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      option.name,
                                      style: AppTypography.body.copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: const Color(0xFF111318),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      option.subtitle,
                                      style: AppTypography.caption.copyWith(
                                        color: const Color(0xFF5D6573),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (option.id == activeBuildingId)
                                const Icon(
                                  CupertinoIcons.check_mark_circled_solid,
                                  color: Color(0xFF2E6BFF),
                                  size: 20,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  List<_BuildingOption> _collectBuildingOptions(
    List<ResidentBuilding> residentBuildings,
    List<UnitOccupancy> occupancies,
  ) {
    final map = <String, _BuildingOption>{};

    for (final b in residentBuildings) {
      if (b.id.isEmpty) continue;
      map[b.id] = _BuildingOption(
        id: b.id,
        name: b.name,
        subtitle: 'Membership: ${b.membershipStatus}',
      );
    }

    for (final o in occupancies) {
      final id = o.buildingId;
      if (id == null || id.isEmpty) continue;
      map.putIfAbsent(
        id,
        () => _BuildingOption(
          id: id,
          name: o.buildingName ?? 'Building',
          subtitle: 'Unit ${o.unitNumber ?? '-'}',
        ),
      );
    }

    return map.values.toList();
  }
}

class _BuildingOption {
  const _BuildingOption({
    required this.id,
    required this.name,
    required this.subtitle,
  });

  final String id;
  final String name;
  final String subtitle;
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    const rowHeight = 64.0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: rowHeight,
            height: rowHeight,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF1FF),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFD7E5FF)),
            ),
            child: Icon(icon, size: 22, color: const Color(0xFF2E6BFF)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              constraints: const BoxConstraints(minHeight: rowHeight),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F9FC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE8ECF2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppTypography.caption.copyWith(
                      color: const Color(0xFF5D6573),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: AppTypography.body.copyWith(
                      color: const Color(0xFF111318),
                      fontWeight: FontWeight.w600,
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

class _BottomSheetContainer extends StatelessWidget {
  const _BottomSheetContainer({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final topSafeArea = MediaQuery.paddingOf(context).top;

    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        width: double.infinity,
        margin: EdgeInsets.zero,
        constraints: BoxConstraints(
          maxHeight: screenHeight - topSafeArea - AppSpacing.md,
        ),
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: CupertinoColors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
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
                      title,
                      style: AppTypography.title.copyWith(
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF111318),
                      ),
                    ),
                  ),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Icon(
                      CupertinoIcons.xmark_circle_fill,
                      color: Color(0xFF5D6573),
                      size: 24,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: const Size(30, 30),
      onPressed: onPressed,
      child: Icon(icon, size: 18, color: const Color(0xFF111318)),
    );
  }
}

class _HeroBackgroundImage extends StatelessWidget {
  const _HeroBackgroundImage({
    required this.imageUrl,
    required this.transitionKey,
  });

  final String? imageUrl;
  final String transitionKey;

  @override
  Widget build(BuildContext context) {
    if (imageUrl == null || imageUrl!.isEmpty) {
      return ColoredBox(
        color: const Color(0xFFBDC1CC),
        child: Center(
          child: Icon(
            CupertinoIcons.building_2_fill,
            size: 48,
            color: const Color(0xFF4A4F5A).withValues(alpha: 0.55),
          ),
        ),
      );
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 650),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: CachedNetworkImage(
        key: ValueKey('hero-$transitionKey'),
        imageUrl: imageUrl!,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        alignment: Alignment.center,
        fadeInDuration: const Duration(milliseconds: 350),
        fadeOutDuration: const Duration(milliseconds: 250),
        placeholder: (_, imageUrl) =>
            const ColoredBox(color: Color(0xFFBDC1CC)),
        errorWidget: (_, imageUrl, error) => ColoredBox(
          color: const Color(0xFFBDC1CC),
          child: Center(
            child: Icon(
              CupertinoIcons.photo,
              size: 40,
              color: const Color(0xFF4A4F5A).withValues(alpha: 0.5),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroProfileButton extends StatelessWidget {
  const _HeroProfileButton({required this.userName});

  final String userName;

  String get _initials {
    final parts = userName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: const Size(36, 36),
      onPressed: () => context.push(RoutePaths.profile),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: const Color(0xFF111318),
          shape: BoxShape.circle,
          border: Border.all(
            color: CupertinoColors.white.withValues(alpha: 0.70),
          ),
        ),
        child: Center(
          child: Text(
            _initials,
            style: AppTypography.bodySm.copyWith(
              color: CupertinoColors.white,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroIconButton extends StatelessWidget {
  const _HeroIconButton({
    required this.icon,
    required this.onPressed,
    this.badgeCount = 0,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final iconWidget = Icon(icon, size: 18, color: const Color(0xFF111318));
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: const Size(30, 30),
      onPressed: onPressed,
      child: badgeCount > 0
          ? NotificationBadgeIcon(
              icon: icon,
              badgeCount: badgeCount,
              size: 24,
              color: const Color(0xFF111318),
            )
          : iconWidget,
    );
  }
}

class _HeroToolbarGlass extends StatelessWidget {
  const _HeroToolbarGlass({
    required this.buildingName,
    required this.onInfoPressed,
    required this.onSwitchPressed,
  });

  final String buildingName;
  final VoidCallback onInfoPressed;
  final VoidCallback onSwitchPressed;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          constraints: const BoxConstraints(minHeight: 42, maxWidth: 280),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: CupertinoColors.white.withValues(alpha: 0.48),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: CupertinoColors.white.withValues(alpha: 0.62),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onSwitchPressed,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 132,
                    minHeight: 36,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      buildingName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        color: const Color(0xFF111318),
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              _HeaderIconButton(
                icon: CupertinoIcons.info_circle,
                onPressed: onInfoPressed,
              ),
              _HeaderIconButton(
                icon: CupertinoIcons.chevron_down,
                onPressed: onSwitchPressed,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroUserGlass extends StatelessWidget {
  const _HeroUserGlass({required this.userName, required this.unreadCount});

  final String userName;
  final int unreadCount;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: CupertinoColors.white.withValues(alpha: 0.48),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: CupertinoColors.white.withValues(alpha: 0.62),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _HeroIconButton(
                icon: CupertinoIcons.bell,
                badgeCount: unreadCount,
                onPressed: () => context.push(RoutePaths.notifications),
              ),
              const SizedBox(width: 18),
              _HeroProfileButton(userName: userName),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeatherBlock extends StatelessWidget {
  const _WeatherBlock({required this.weather, this.backgroundAssetPath});

  final BuildingWeather weather;
  final String? backgroundAssetPath;

  static const _iconSize = 48.0;

  Widget _weatherIcon(String? iconUrl) {
    if (iconUrl != null) {
      return CachedNetworkImage(
        imageUrl: iconUrl,
        width: _iconSize,
        height: _iconSize,
        fit: BoxFit.contain,
        errorWidget: (_, imageUrl, error) => const Icon(
          CupertinoIcons.cloud_sun_fill,
          size: 44,
          color: CupertinoColors.white,
        ),
      );
    }
    return const Icon(
      CupertinoIcons.cloud_sun_fill,
      size: 44,
      color: Color(0xFF111318),
    );
  }

  @override
  Widget build(BuildContext context) {
    final temp = weather.temperatureC;
    final iconUrl = weather.weatherIconUrl;
    final hasBackground =
        backgroundAssetPath != null && backgroundAssetPath!.isNotEmpty;

    if (temp == null && iconUrl == null) {
      return const SizedBox.shrink();
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Stack(
        children: [
          if (hasBackground)
            Positioned.fill(
              child: Image.asset(
                backgroundAssetPath!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    Container(color: CupertinoColors.systemGrey4),
              ),
            ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    CupertinoColors.black.withValues(alpha: 0.08),
                    CupertinoColors.black.withValues(alpha: 0.34),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _weatherIcon(iconUrl),
                if (temp != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    '${temp.round()}°',
                    style: AppTypography.headline.copyWith(
                      color: CupertinoColors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      height: 1,
                      letterSpacing: -1,
                      shadows: const [
                        Shadow(
                          blurRadius: 12,
                          color: Color(0x66000000),
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String? _weatherBackgroundAsset(ThemeVisualContext context) {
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

class _WeatherBlockPlaceholder extends StatelessWidget {
  const _WeatherBlockPlaceholder();

  @override
  Widget build(BuildContext context) {
    return AppShimmer.wrap(
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          SkeletonBox(width: 48, height: 48, radius: AppRadius.sm),
          SizedBox(height: AppSpacing.xs),
          SkeletonBox(width: 64, height: 40),
          SizedBox(height: 4),
          SkeletonBox(width: 96, height: 16),
        ],
      ),
    );
  }
}
