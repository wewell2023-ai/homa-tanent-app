import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';

import '../../../../design_system/design_system.dart';
import '../../domain/entities/building_theme.dart';
import '../../domain/logic/dynamic_image_resolver.dart';

class BuildingHeroWidget extends StatelessWidget {
  const BuildingHeroWidget({
    super.key,
    this.theme,
    required this.visualContext,
    this.topOverlay,
    this.bottomOverlay,
    this.fullBleed = false,
    this.height,
  });

  final BuildingTheme? theme;
  final ThemeVisualContext visualContext;
  final Widget? topOverlay;
  final Widget? bottomOverlay;

  /// Edge-to-edge hero (home). When false, rounded card in theme studio.
  final bool fullBleed;
  final double? height;

  static const double defaultFullBleedHeight = 460;

  @override
  Widget build(BuildContext context) {
    final imageUrl = theme == null
        ? null
        : resolveThemeImage(theme!, visualContext);
    final transitionKey = theme == null
        ? 'no-theme-${visualContext.weather.name}-${visualContext.time.name}'
        : '${theme!.id}-${visualContext.weather.name}-${visualContext.time.name}';

    final stack = Stack(
      fit: StackFit.expand,
      children: [
        _HeroImageLayer(imageUrl: imageUrl, transitionKey: transitionKey),
        if (topOverlay != null)
          Positioned(top: 0, left: 0, right: 0, child: topOverlay!),
        if (bottomOverlay != null)
          Positioned(left: 0, right: 0, bottom: 0, child: bottomOverlay!),
      ],
    );

    if (fullBleed) {
      final screenWidth = MediaQuery.sizeOf(context).width;
      return SizedBox(
        width: screenWidth,
        height: height ?? defaultFullBleedHeight,
        child: stack,
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: AspectRatio(aspectRatio: 16 / 10, child: stack),
    );
  }
}

class _HeroImageLayer extends StatelessWidget {
  const _HeroImageLayer({required this.imageUrl, required this.transitionKey});

  final String? imageUrl;
  final String transitionKey;

  @override
  Widget build(BuildContext context) {
    if (imageUrl == null || imageUrl!.isEmpty) {
      return ColoredBox(
        color: AppColors.muted,
        child: Center(
          child: Icon(
            CupertinoIcons.building_2_fill,
            size: 48,
            color: AppColors.textSecondary.withValues(alpha: 0.45),
          ),
        ),
      );
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 650),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: CachedNetworkImage(
        key: ValueKey('img-$transitionKey'),
        imageUrl: imageUrl!,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        alignment: Alignment.center,
        fadeInDuration: const Duration(milliseconds: 350),
        fadeOutDuration: const Duration(milliseconds: 250),
        placeholder: (_, _) => const ColoredBox(color: AppColors.muted),
        errorWidget: (_, _, _) => ColoredBox(
          color: AppColors.muted,
          child: Center(
            child: Icon(
              CupertinoIcons.photo,
              size: 40,
              color: AppColors.textSecondary.withValues(alpha: 0.45),
            ),
          ),
        ),
      ),
    );
  }
}
