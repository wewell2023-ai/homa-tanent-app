import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../../widgets/liquid_glass_tab_bar.dart';
import '../services/staff_offline_sync_service.dart';

class StaffHomeShell extends ConsumerStatefulWidget {
  const StaffHomeShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<StaffHomeShell> createState() => _StaffHomeShellState();
}

class _StaffHomeShellState extends ConsumerState<StaffHomeShell> {
  @override
  Widget build(BuildContext context) {
    ref.watch(staffOfflineSyncBootstrapProvider);

    return ColoredBox(
      color: AppColors.background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.navigationShell,
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              top: false,
              left: false,
              right: false,
              minimum: const EdgeInsets.only(bottom: 20),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: LiquidGlassTabBar.horizontalMargin,
                ),
                child: LiquidGlassTabBar(
                  items: const [
                    LiquidGlassTabItem(
                      icon: CupertinoIcons.square_grid_2x2_fill,
                      label: 'Home',
                    ),
                    LiquidGlassTabItem(
                      icon: CupertinoIcons.checkmark_square,
                      label: 'Tasks',
                    ),
                    LiquidGlassTabItem(
                      icon: CupertinoIcons.chat_bubble_2_fill,
                      label: 'Messages',
                    ),
                    LiquidGlassTabItem(
                      icon: CupertinoIcons.sparkles,
                      label: 'Building OS',
                    ),
                    LiquidGlassTabItem(
                      icon: CupertinoIcons.person_fill,
                      label: 'Profile',
                    ),
                  ],
                  currentIndex: widget.navigationShell.currentIndex,
                  onTap: (index) {
                    widget.navigationShell.goBranch(
                      index,
                      initialLocation:
                          index == widget.navigationShell.currentIndex,
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
