import 'package:flutter/cupertino.dart';

import '../design_system/design_system.dart';

class StaleDataBanner extends StatelessWidget {
  const StaleDataBanner({
    super.key,
    this.message = 'Connection lost. Showing your last available data.',
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      color: StatusColors.forTone(StatusTone.warning).background,
      child: Row(
        children: [
          Icon(
            CupertinoIcons.wifi_slash,
            size: 16,
            color: StatusColors.forTone(StatusTone.warning).foreground,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: AppTypography.caption.copyWith(
                color: StatusColors.forTone(StatusTone.warning).foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
