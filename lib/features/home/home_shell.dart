import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/design_system.dart';
import '../resident_assistant/screens/resident_assistant_screen.dart';
import '../../widgets/liquid_glass_tab_bar.dart';

/// Root tab shell: full-bleed content; floating glass bar in the bottom safe area only.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _mainTabs = [
    LiquidGlassTabItem(
      svgAsset: 'lib/features/assets/icons/Home.svg',
      label: 'Home',
    ),
    LiquidGlassTabItem(icon: CupertinoIcons.calendar, label: 'Calendar'),
    LiquidGlassTabItem(
      svgAsset: 'lib/features/assets/icons/Unit.svg',
      label: 'Unit',
    ),
  ];

  static const _aiTabIndex = 3;

  int get _mainTabIndex {
    final index = navigationShell.currentIndex;
    return index < _mainTabs.length ? index : -1;
  }

  void _onMainTabSelected(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  void _onAiTabSelected(BuildContext context) {
    showCupertinoModalPopup<void>(
      context: context,
      barrierColor: const Color(0x24000000),
      builder: (context) {
        return const ResidentAssistantScreen(
          embedded: true,
          showIntro: true,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final barWidth =
        (screenWidth -
                (LiquidGlassTabBar.horizontalMargin * 2) -
                LiquidGlassTabBar.aiButtonSize -
                LiquidGlassTabBar.aiButtonGap)
            .clamp(220.0, 310.0)
            .toDouble();

    return ColoredBox(
      color: AppColors.background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          navigationShell,
          if (navigationShell.currentIndex != _aiTabIndex)
            Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                top: false,
                left: false,
                right: false,
                minimum: const EdgeInsets.only(bottom: 6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: LiquidGlassTabBar.horizontalMargin,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      SizedBox(
                        width: barWidth,
                        child: LiquidGlassTabBar(
                          items: _mainTabs,
                          currentIndex: _mainTabIndex,
                          onTap: _onMainTabSelected,
                        ),
                      ),
                      const Spacer(),
                      Transform.translate(
                        offset: const Offset(-6, 0),
                        child: LiquidGlassAiTabButton(
                          selected: navigationShell.currentIndex == _aiTabIndex,
                          onTap: () => _onAiTabSelected(context),
                        ),
                      ),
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
