import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/tab_shell_padding.dart';

class ServiceCenterScreen extends StatelessWidget {
  const ServiceCenterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final departments = [
      _Dept(
        label: 'Maintenance',
        subtitle: 'Repairs & building issues',
        type: 'maintenance',
        icon: CupertinoIcons.wrench_fill,
        color: const Color(0xFF3B82F6),
      ),
      _Dept(
        label: 'Billing',
        subtitle: 'Charges & invoices',
        type: 'billing',
        icon: CupertinoIcons.money_dollar_circle_fill,
        color: const Color(0xFF8B5CF6),
      ),
      _Dept(
        label: 'Parking',
        subtitle: 'Visitor & resident parking',
        type: 'parking',
        icon: CupertinoIcons.car_fill,
        color: const Color(0xFF22C55E),
      ),
      _Dept(
        label: 'Access',
        subtitle: 'Keys, fobs & entry',
        type: 'access',
        icon: CupertinoIcons.lock_fill,
        color: const Color(0xFF6366F1),
      ),
      _Dept(
        label: 'Move requests',
        subtitle: 'Move-in & move-out',
        type: 'move',
        icon: CupertinoIcons.cube_box_fill,
        color: const Color(0xFFF59E0B),
      ),
      _Dept(
        label: 'Building office',
        subtitle: 'General inquiries',
        type: 'general',
        icon: CupertinoIcons.building_2_fill,
        color: AppColors.primary,
      ),
    ];

    return CupertinoPageScaffold(
      backgroundColor: AppColors.background,
      navigationBar: CupertinoNavigationBar(
        backgroundColor: AppColors.surface.withValues(alpha: 0.88),
        border: null,
        middle: const Text('Community'),
      ),
      child: SafeArea(
        bottom: false,
        child: ListView.separated(
          padding: TabShellPadding.scroll(
            context,
            base: const EdgeInsets.all(AppSpacing.lg),
          ),
          itemCount: departments.length,
          separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final dept = departments[index];
            return GestureDetector(
              onTap: () => context.push(
                RoutePaths.conversationsForType(dept.type),
              ),
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: dept.color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: Icon(dept.icon, color: dept.color),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            dept.label,
                            style: AppTypography.title.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            dept.subtitle,
                            style: AppTypography.bodySm.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      CupertinoIcons.chevron_right,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Dept {
  const _Dept({
    required this.label,
    required this.subtitle,
    required this.type,
    required this.icon,
    required this.color,
  });

  final String label;
  final String subtitle;
  final String type;
  final IconData icon;
  final Color color;
}
