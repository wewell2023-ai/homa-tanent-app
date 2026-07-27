import 'package:flutter/cupertino.dart';

import '../design_system/design_system.dart';

/// Cupertino page wrapper with consistent nav bar styling.
class AppPageScaffold extends StatelessWidget {
  const AppPageScaffold({
    super.key,
    required this.title,
    required this.body,
    this.trailing,
    this.leading,
  });

  final String title;
  final Widget body;
  final Widget? trailing;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: AppColors.background,
      navigationBar: CupertinoNavigationBar(
        backgroundColor: CupertinoColors.systemBackground.withValues(
          alpha: 0.78,
        ),
        border: const Border(
          bottom: BorderSide(color: AppColors.border, width: 0.5),
        ),
        padding: const EdgeInsetsDirectional.only(
          start: 10,
          end: 10,
          bottom: 4,
        ),
        middle: Text(
          title,
          style: AppTypography.title.copyWith(
            color: AppColors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
          ),
        ),
        leading: leading,
        trailing: trailing,
      ),
      child: SafeArea(child: body),
    );
  }
}
