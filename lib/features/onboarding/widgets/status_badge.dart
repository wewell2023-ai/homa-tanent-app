import 'package:flutter/cupertino.dart';
import 'package:building_management_app/design_system/design_tokens.dart';

/// Small status pill showing verification / pending / rejected etc.
class StatusBadge extends StatelessWidget {
  final String status;
  final String? label;
  const StatusBadge({Key? key, required this.status, this.label})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    final s = status.toLowerCase();
    Color bg = AppColors.blue500;
    IconData icon = CupertinoIcons.question;

    if (s.contains('verified') ||
        s.contains('verified_owner') ||
        s.contains('verified_resident') ||
        s.contains('owner') ||
        s.contains('resident') ||
        s.contains('tenant')) {
      bg = AppColors.success;
      icon = CupertinoIcons.check_mark;
    } else if (s.contains('pending')) {
      bg = AppColors.warning;
      icon = CupertinoIcons.time;
    } else if (s.contains('rejected')) {
      bg = AppColors.error;
      icon = CupertinoIcons.clear_thick_circled;
    } else if (s.contains('suspend') || s.contains('suspended')) {
      bg = CupertinoColors.systemGrey;
      icon = CupertinoIcons.exclamationmark_triangle;
    }

    final text = label ?? _humanize(status);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.small,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: CupertinoColors.white),
          const SizedBox(width: AppSpacing.xsmall),
          Text(
            text,
            style: AppTypography.micro.copyWith(
              color: CupertinoColors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  String _humanize(String s) {
    final parts = s.replaceAll('_', ' ').split(' ');
    return parts
        .map((p) => p.isEmpty ? p : '${p[0].toUpperCase()}${p.substring(1)}')
        .join(' ');
  }
}
