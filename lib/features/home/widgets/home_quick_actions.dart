import 'package:flutter/cupertino.dart';

import '../../../design_system/design_system.dart';

class HomeQuickAction {
  const HomeQuickAction({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
    this.subtitle,
    this.enabled = true,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final String? subtitle;
  final bool enabled;
}

/// A compact 2x2 grid of quick action cards designed for a premium look.
class HomeQuickActionsRow extends StatelessWidget {
  const HomeQuickActionsRow({
    super.key,
    required this.title,
    this.onViewAll,
    this.icon,
    this.showHeader = true,
    required this.actions,
  });

  final String title;
  final VoidCallback? onViewAll;
  final IconData? icon;
  final bool showHeader;
  final List<HomeQuickAction> actions;

  @override
  Widget build(BuildContext context) {
    if (actions.isEmpty) return const SizedBox.shrink();

    // chunk into rows of 2
    final rows = <List<HomeQuickAction>>[];
    for (var i = 0; i < actions.length; i += 2) {
      final end = (i + 2) > actions.length ? actions.length : (i + 2);
      rows.add(actions.sublist(i, end));
    }

    // Cards now use intrinsic height for optimal content fit

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHeader) ...[
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    if (icon != null) ...[
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: Icon(icon, size: 18, color: AppColors.primary),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Text(
                      title,
                      style: icon != null
                          ? const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            )
                          : AppTypography.title.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                    ),
                  ],
                ),
              ),
              if (onViewAll != null)
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  onPressed: onViewAll,
                  child: Text(
                    'View all',
                    style:
                        (icon != null
                                ? AppTypography.label
                                : AppTypography.bodySm)
                            .copyWith(
                              color: AppColors.accent,
                              fontWeight: FontWeight.w700,
                            ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        Column(
          children: [
            for (var r = 0; r < rows.length; r++) ...[
              IntrinsicHeight(
                child: Row(
                  children: [
                    Expanded(child: _QuickActionCard(action: rows[r][0])),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: rows[r].length > 1
                          ? _QuickActionCard(action: rows[r][1])
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
              if (r != rows.length - 1) const SizedBox(height: AppSpacing.md),
            ],
          ],
        ),
      ],
    );
  }
}

class _QuickActionCard extends StatefulWidget {
  const _QuickActionCard({required this.action});

  final HomeQuickAction action;

  @override
  State<_QuickActionCard> createState() => _QuickActionCardState();
}

class _QuickActionCardState extends State<_QuickActionCard> {
  bool _pressed = false;

  void _setPressed(bool v) {
    if (mounted) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final action = widget.action;
    final accentBg = action.color.withValues(
      alpha: action.enabled ? 0.12 : 0.06,
    );
    final iconColor = action.enabled ? action.color : AppColors.textSecondary;
    final titleColor = action.enabled
        ? AppColors.textPrimary
        : AppColors.textSecondary;

    return AnimatedScale(
      scale: action.enabled && _pressed ? 0.98 : 1.0,
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOutCubic,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: action.enabled ? action.onTap : null,
        onTapDown: action.enabled ? (_) => _setPressed(true) : null,
        onTapUp: action.enabled ? (_) => _setPressed(false) : null,
        onTapCancel: action.enabled ? () => _setPressed(false) : null,
        child: Opacity(
          opacity: action.enabled ? 1 : 0.55,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: AppColors.border),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0A000000),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                  spreadRadius: -2,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: accentBg,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Center(
                    child: Icon(action.icon, color: iconColor, size: 28),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  action.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.body.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: titleColor,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
