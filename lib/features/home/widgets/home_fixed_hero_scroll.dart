import 'package:flutter/cupertino.dart';

import '../../theme_engine/presentation/widgets/building_hero_widget.dart';
import '../../../widgets/tab_shell_padding.dart';
import 'home_blur_scroll_panel.dart';

/// Fixed hero background; blur scroll panel slides over pinned foreground content.
class HomeFixedHeroScrollView extends StatelessWidget {
  const HomeFixedHeroScrollView({
    super.key,
    required this.hero,
    required this.heroForeground,
    required this.onRefresh,
    required this.content,
    this.pageStorageKey,
    this.heroHeight = BuildingHeroWidget.defaultFullBleedHeight,
    this.heroOverlap = 72,
  });

  final Widget hero;
  final Widget heroForeground;
  final Future<void> Function() onRefresh;
  final Widget content;
  final PageStorageKey<String>? pageStorageKey;
  final double heroHeight;
  final double heroOverlap;

  @override
  Widget build(BuildContext context) {
    final tabBottom = TabShellPadding.scroll(context).bottom;
    final minPanelHeight =
        MediaQuery.sizeOf(context).height - heroHeight - tabBottom;

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned(top: 0, left: 0, right: 0, height: heroHeight, child: hero),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: heroHeight,
          child: ClipRect(child: heroForeground),
        ),
        Positioned.fill(
          child: ClipRect(
            child: CustomScrollView(
              key: pageStorageKey,
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              slivers: [
                CupertinoSliverRefreshControl(onRefresh: onRefresh),
                SliverToBoxAdapter(child: SizedBox(height: heroHeight)),
                SliverToBoxAdapter(
                  child: Transform.translate(
                    offset: Offset(0, -heroOverlap),
                    child: HomeBlurScrollPanel(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: minPanelHeight),
                        child: content,
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(height: heroOverlap + tabBottom),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
