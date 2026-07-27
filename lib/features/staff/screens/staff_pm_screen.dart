import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../../../widgets/tab_shell_padding.dart';
import '../models/staff_my_day.dart';
import '../services/staff_pm_service.dart';
import '../../../services/api/dio_provider.dart';

final staffPmServiceProvider = Provider<StaffPmService>((ref) {
  return StaffPmService(ref.watch(dioProvider));
});

class StaffPmScreen extends ConsumerStatefulWidget {
  const StaffPmScreen({super.key});

  @override
  ConsumerState<StaffPmScreen> createState() => _StaffPmScreenState();
}

class _StaffPmScreenState extends ConsumerState<StaffPmScreen> {
  String _bucket = 'today';
  late Future<({List<StaffDayItem> today, List<StaffDayItem> week, List<StaffDayItem> overdue})> _load;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    final service = ref.read(staffPmServiceProvider);
    _load = () async {
      final today = await service.queue(bucket: 'today');
      final week = await service.queue(bucket: 'week');
      final overdue = await service.queue(bucket: 'overdue');
      return (today: today, week: week, overdue: overdue);
    }();
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('Preventive maintenance')),
      child: SafeArea(
        child: FutureBuilder(
          future: _load,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const LoadingIndicator(variant: LoadingVariant.skeletonPage);
            }
            if (snapshot.hasError) {
              return ErrorState(
                message: snapshot.error.toString(),
                onRetry: () => setState(_reload),
              );
            }
            final data = snapshot.data!;
            final items = switch (_bucket) {
              'week' => data.week,
              'overdue' => data.overdue,
              _ => data.today,
            };

            return ListView(
              padding: TabShellPadding.scroll(context, base: const EdgeInsets.all(AppSpacing.lg)),
              children: [
                CupertinoSlidingSegmentedControl<String>(
                  groupValue: _bucket,
                  children: const {
                    'today': Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: Text('Due today'),
                    ),
                    'week': Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: Text('This week'),
                    ),
                    'overdue': Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: Text('Overdue'),
                    ),
                  },
                  onValueChanged: (value) {
                    if (value == null) return;
                    setState(() => _bucket = value);
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                if (items.isEmpty)
                  Text(
                    'No PM tasks in this bucket.',
                    style: AppTypography.body.copyWith(color: AppColors.textSecondary),
                  )
                else
                  ...items.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: CupertinoButton(
                        padding: EdgeInsets.zero,
                        onPressed: () => context.push(
                          RoutePaths.staffTaskDetail(item.kind.value, item.id),
                        ),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.title, style: AppTypography.label),
                              if (item.dueDate != null)
                                Text(
                                  'Due ${item.dueDate}',
                                  style: AppTypography.caption.copyWith(
                                    color: item.isOverdue
                                        ? AppColors.danger
                                        : AppColors.textSecondary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
