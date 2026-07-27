import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design_system/design_system.dart';
import '../../../../widgets/error_state.dart';
import '../../../../widgets/loading_indicator.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../onboarding/models/resident_session.dart';
import '../../domain/entities/building_theme.dart';
import '../providers/theme_engine_providers.dart';
import '../widgets/building_hero_widget.dart';

class ThemeSelectorScreen extends ConsumerStatefulWidget {
  const ThemeSelectorScreen({super.key});

  @override
  ConsumerState<ThemeSelectorScreen> createState() =>
      _ThemeSelectorScreenState();
}

class _ThemeSelectorScreenState extends ConsumerState<ThemeSelectorScreen> {
  String? _selectedBuildingId;

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final themesAsync = ref.watch(buildingThemesProvider);
    final selectedThemeId = ref.watch(selectedThemeIdProvider);
    final visualContext = ref.watch(currentVisualContextProvider);
    final assignState = ref.watch(themeAssignmentControllerProvider);

    final buildings =
        auth.resident?.residentBuildings ?? const <ResidentBuilding>[];
    _selectedBuildingId ??= buildings.firstOrNull?.id;

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Building Theme Studio'),
      ),
      child: SafeArea(
        child: themesAsync.when(
          loading: () =>
              const LoadingIndicator(variant: LoadingVariant.skeletonPage),
          error: (error, _) => ErrorState(message: error.toString()),
          data: (themes) {
            final selectedTheme = pickThemeBySelection(themes, selectedThemeId);

            return ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                if (selectedTheme != null)
                  BuildingHeroWidget(
                    theme: selectedTheme,
                    visualContext: visualContext,
                    topOverlay: _ThemePreviewLabel(
                      title: buildings
                          .firstWhere(
                            (b) => b.id == _selectedBuildingId,
                            orElse: () =>
                                buildings.firstOrNull ??
                                const ResidentBuilding(
                                  id: '',
                                  name: 'Your building',
                                  membershipStatus: 'unknown',
                                ),
                          )
                          .name,
                      subtitle:
                          '${visualContext.weather.name} · ${visualContext.time.name}',
                      badge: selectedTheme.name,
                    ),
                  ),
                const SizedBox(height: AppSpacing.lg),
                _VisualContextControls(
                  weather: visualContext.weather,
                  onWeatherChanged: (state) {
                    ref.read(weatherOverrideProvider.notifier).state = state;
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Select building',
                  style: AppTypography.title.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _BuildingPicker(
                  buildings: buildings,
                  selectedBuildingId: _selectedBuildingId,
                  onChanged: (buildingId) {
                    setState(() => _selectedBuildingId = buildingId);
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Available themes',
                  style: AppTypography.title.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                ...themes.map(
                  (theme) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: () {
                        ref.read(selectedThemeIdProvider.notifier).state =
                            theme.id;
                      },
                      child: BuildingHeroWidget(
                        theme: theme,
                        visualContext: visualContext,
                        topOverlay: _ThemePreviewLabel(
                          title: theme.name,
                          subtitle: 'Theme slug: ${theme.slug}',
                          badge: theme.isActive ? 'Active' : 'Inactive',
                        ),
                      ),
                    ),
                  ),
                ),
                if (assignState.hasError)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Text(
                      assignState.error.toString(),
                      style: AppTypography.bodySm.copyWith(
                        color: AppColors.error,
                      ),
                    ),
                  ),
                CupertinoButton.filled(
                  onPressed:
                      assignState.isLoading ||
                          selectedTheme == null ||
                          _selectedBuildingId == null ||
                          _selectedBuildingId!.isEmpty
                      ? null
                      : () async {
                          await ref
                              .read(themeAssignmentControllerProvider.notifier)
                              .assignTheme(
                                buildingId: _selectedBuildingId!,
                                themeId: selectedTheme.id,
                              );
                          if (!context.mounted) return;
                          if (!ref
                              .read(themeAssignmentControllerProvider)
                              .hasError) {
                            showCupertinoDialog<void>(
                              context: context,
                              builder: (_) => CupertinoAlertDialog(
                                title: const Text('Theme applied'),
                                content: const Text(
                                  'Building visuals updated successfully.',
                                ),
                                actions: [
                                  CupertinoDialogAction(
                                    onPressed: () =>
                                        Navigator.of(context).pop(),
                                    child: const Text('OK'),
                                  ),
                                ],
                              ),
                            );
                          }
                        },
                  child: Text(
                    assignState.isLoading ? 'Applying…' : 'Apply Theme',
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _BuildingPicker extends StatelessWidget {
  const _BuildingPicker({
    required this.buildings,
    required this.selectedBuildingId,
    required this.onChanged,
  });

  final List<ResidentBuilding> buildings;
  final String? selectedBuildingId;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    if (buildings.isEmpty) {
      return Text(
        'No buildings available in your session.',
        style: AppTypography.body.copyWith(color: AppColors.textSecondary),
      );
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: buildings
            .map((building) {
              final selected = selectedBuildingId == building.id;
              return CupertinoButton(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                onPressed: () => onChanged(building.id),
                child: Row(
                  children: [
                    Icon(
                      selected
                          ? CupertinoIcons.largecircle_fill_circle
                          : CupertinoIcons.circle,
                      color: selected
                          ? AppColors.primary
                          : AppColors.textSecondary,
                      size: 18,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            building.name,
                            style: AppTypography.body.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                          if (building.slug != null)
                            Text(
                              building.slug!,
                              style: AppTypography.caption.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            })
            .toList(growable: false),
      ),
    );
  }
}

class _VisualContextControls extends StatelessWidget {
  const _VisualContextControls({
    required this.weather,
    required this.onWeatherChanged,
  });

  final ThemeWeatherState weather;
  final ValueChanged<ThemeWeatherState> onWeatherChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Weather state',
          style: AppTypography.title.copyWith(color: AppColors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: ThemeWeatherState.values
              .map((state) {
                final selected = weather == state;
                return CupertinoButton(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 6,
                  ),
                  color: selected ? AppColors.primary : AppColors.surface,
                  onPressed: () => onWeatherChanged(state),
                  child: Text(
                    state.name,
                    style: AppTypography.caption.copyWith(
                      color: selected
                          ? CupertinoColors.white
                          : AppColors.textSecondary,
                    ),
                  ),
                );
              })
              .toList(growable: false),
        ),
      ],
    );
  }
}

class _ThemePreviewLabel extends StatelessWidget {
  const _ThemePreviewLabel({
    required this.title,
    required this.subtitle,
    required this.badge,
  });

  final String title;
  final String subtitle;
  final String badge;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0x66FFFFFF),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              badge,
              style: AppTypography.caption.copyWith(
                color: CupertinoColors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            title,
            style: AppTypography.headline.copyWith(
              color: CupertinoColors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            subtitle,
            style: AppTypography.bodySm.copyWith(
              color: const Color(0xD9FFFFFF),
            ),
          ),
        ],
      ),
    );
  }
}
