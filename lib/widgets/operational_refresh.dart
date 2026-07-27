import 'package:flutter/cupertino.dart';

import '../design_system/design_system.dart';

/// Standard Cupertino pull-to-refresh wrapper for operational list screens.
class OperationalRefreshScrollView extends StatelessWidget {
  const OperationalRefreshScrollView({
    super.key,
    required this.onRefresh,
    required this.slivers,
    this.padding,
    this.controller,
    this.pageStorageKey,
  });

  final Future<void> Function() onRefresh;
  final List<Widget> slivers;
  final EdgeInsetsGeometry? padding;
  final ScrollController? controller;
  final PageStorageKey<String>? pageStorageKey;

  factory OperationalRefreshScrollView.list({
    required Future<void> Function() onRefresh,
    required List<Widget> children,
    EdgeInsetsGeometry padding = const EdgeInsets.all(AppSpacing.md),
    ScrollController? controller,
    PageStorageKey<String>? pageStorageKey,
  }) {
    return OperationalRefreshScrollView(
      onRefresh: onRefresh,
      padding: padding,
      controller: controller,
      pageStorageKey: pageStorageKey,
      slivers: [
        SliverPadding(
          padding: padding,
          sliver: SliverList(
            delegate: SliverChildListDelegate(children),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      key: pageStorageKey,
      controller: controller,
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      slivers: [
        CupertinoSliverRefreshControl(onRefresh: onRefresh),
        ...slivers,
      ],
    );
  }
}
