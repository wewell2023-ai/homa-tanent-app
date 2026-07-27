import 'package:flutter/cupertino.dart';

import 'liquid_glass_tab_bar.dart';

/// Bottom padding for scroll content inside tab shell (above floating nav).
class TabShellPadding {
  TabShellPadding._();

  static EdgeInsets scroll(BuildContext context, {EdgeInsets? base}) {
    final bottom = LiquidGlassTabBar.reservedBottom(context);
    if (base == null) {
      return EdgeInsets.only(bottom: bottom);
    }
    return base.copyWith(bottom: base.bottom + bottom);
  }
}
