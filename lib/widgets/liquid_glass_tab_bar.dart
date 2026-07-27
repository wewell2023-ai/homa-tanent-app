import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../design_system/design_system.dart';

class LiquidGlassTabItem {
  const LiquidGlassTabItem({
    this.icon,
    this.svgAsset,
    required this.label,
    this.badgeCount = 0,
  });

  final IconData? icon;
  final String? svgAsset;
  final String label;
  final int badgeCount;
}

/// Floating tab bar with minimal, high-contrast "sharp color" styling.
class LiquidGlassTabBar extends StatelessWidget {
  const LiquidGlassTabBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  final List<LiquidGlassTabItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  static const double barHeight = 62;
  static const double bottomMargin = 20;
  static const double horizontalMargin = 20;
  static const double aiButtonGap = 12;
  static const double aiButtonSize = 64;
  static const double _barRadius = barHeight / 2;

  /// Bottom inset for tab content (safe area + floating bar + spacing).
  static double reservedBottom(BuildContext context) {
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    return safeBottom + bottomMargin + barHeight + bottomMargin;
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(_barRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFF111827).withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(_barRadius),
            border: Border.all(
              color: CupertinoColors.white.withValues(alpha: 0.08),
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 40,
                spreadRadius: 0,
                offset: Offset(0, 20),
              ),
            ],
          ),
          child: SizedBox(
            height: barHeight,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: [
                  for (var i = 0; i < items.length; i++)
                    Expanded(
                      child: _TabButton(
                        item: items[i],
                        selected: currentIndex >= 0 && currentIndex == i,
                        onTap: () => onTap(i),
                      ),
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

/// Standalone Assistant tab — circular glass button, separate from the main bar.
class LiquidGlassAiTabButton extends StatelessWidget {
  const LiquidGlassAiTabButton({
    super.key,
    required this.selected,
    required this.onTap,
  });

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final size = LiquidGlassTabBar.aiButtonSize;

    return SizedBox(
      width: size,
      height: size,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: ClipOval(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: const [Color(0xFF2E6BFF), Color(0xFF111827)],
                ),
                border: Border.all(
                  color: selected
                      ? const Color(0xFF7DD3FC).withValues(alpha: 0.35)
                      : CupertinoColors.white.withValues(alpha: 0.1),
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x660B1220),
                    blurRadius: 28,
                    spreadRadius: 0,
                    offset: Offset(0, 14),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [_AiSvgIcon()],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AiSvgIcon extends StatelessWidget {
  const _AiSvgIcon();

  static const _assetPath = 'lib/features/assets/icons/Ai.svg';

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      _assetPath,
      width: 32,
      height: 32,
      colorFilter: const ColorFilter.mode(
        CupertinoColors.white,
        BlendMode.srcIn,
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final LiquidGlassTabItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: EdgeInsets.symmetric(
          horizontal: selected ? 16 : 10,
          vertical: selected ? 6 : 4,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
            color: selected
                ? CupertinoColors.white.withValues(alpha: 0.70)
                : CupertinoColors.transparent,
          border: null,
          boxShadow: selected
              ? const [
                  BoxShadow(
                    color: Color(0x22000000),
                    blurRadius: 16,
                    offset: Offset(0, 8),
                  ),
                ]
              : null,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  AnimatedScale(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    scale: selected ? 1.08 : 1.0,
                    child: _NavIcon(
                      icon: item.icon,
                      svgAsset: item.svgAsset,
                      size: selected ? 23 : 21,
                      color: selected
                          ? const Color(0xFF111827)
                          : CupertinoColors.white.withValues(alpha: 0.7),
                    ),
                  ),
                  if (item.badgeCount > 0)
                    Positioned(
                      right: -6,
                      top: -6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 1,
                        ),
                        constraints: const BoxConstraints(minWidth: 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF453A),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: CupertinoColors.white.withValues(
                              alpha: 0.95,
                            ),
                            width: 1.2,
                          ),
                        ),
                        child: Text(
                          item.badgeCount > 9 ? '9+' : '${item.badgeCount}',
                          textAlign: TextAlign.center,
                          style: AppTypography.caption.copyWith(
                            color: CupertinoColors.white,
                            fontSize: 8,
                            fontWeight: FontWeight.w700,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              if (selected) ...[
                const SizedBox(height: 3),
                Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppTypography.caption.copyWith(
                    color: const Color(0xFF111827),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _NavIcon extends StatelessWidget {
  const _NavIcon({
    required this.size,
    required this.color,
    this.icon,
    this.svgAsset,
  });

  final IconData? icon;
  final String? svgAsset;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (svgAsset != null) {
      return SvgPicture.asset(
        svgAsset!,
        width: size,
        height: size,
        colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      );
    }

    return Icon(icon, size: size, color: color);
  }
}
