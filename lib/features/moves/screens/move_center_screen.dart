import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/design_system.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../../../features/auth/utils/active_context.dart';
import '../../../features/auth/utils/property_access.dart';
import '../../../features/onboarding/models/resident_session.dart';
import '../../../widgets/app_page_scaffold.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../../../widgets/operational_refresh.dart';
import '../providers/move_provider.dart';
import '../services/move_service.dart';
import '../utils/move_helpers.dart';
import '../widgets/move_workflow_widgets.dart';

class MoveCenterScreen extends ConsumerStatefulWidget {
  const MoveCenterScreen({super.key});

  @override
  ConsumerState<MoveCenterScreen> createState() => _MoveCenterScreenState();
}

class _MoveCenterScreenState extends ConsumerState<MoveCenterScreen> {
  String _workflow = 'move_in';
  bool _elevator = false;
  DateTime _requestedDate = DateTime.now().add(const Duration(days: 7));
  final _notesController = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  UnitOccupancy? _activeUnit(ResidentSession session) {
    return ActiveContext.current(session).activeOccupancy;
  }

  String _formatApiDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _pickDate() async {
    final picked = await showCupertinoModalPopup<DateTime>(
      context: context,
      builder: (ctx) => Container(
        height: 260,
        color: CupertinoColors.systemBackground.resolveFrom(context),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                CupertinoButton(
                  child: const Text('Done'),
                  onPressed: () => Navigator.pop(ctx, _requestedDate),
                ),
              ],
            ),
            Expanded(
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.date,
                minimumDate: DateTime.now(),
                initialDateTime: _requestedDate,
                onDateTimeChanged: (v) => setState(() => _requestedDate = v),
              ),
            ),
          ],
        ),
      ),
    );
    if (picked != null) setState(() => _requestedDate = picked);
  }

  Future<void> _submit(String unitId) async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref
          .read(moveServiceProvider)
          .submit(
            moveType: _workflow,
            unitId: unitId,
            requestedDate: _formatApiDate(_requestedDate),
            elevatorReservation: _elevator,
            notes: _notesController.text.trim().isEmpty
                ? null
                : _notesController.text.trim(),
          );
      ref.invalidate(myMoveRequestsProvider);
      _notesController.clear();
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authProvider).resident;
    final access = PropertyAccess.fromSession(session: session);
    if (session == null || !access.canAccessMoveCenter) {
      return const AppPageScaffold(
        title: 'Move Center',
        body: EmptyState(
          title: 'Move Center unavailable',
          message: 'Complete onboarding before coordinating a move.',
          icon: CupertinoIcons.house,
        ),
      );
    }

    final unit = _activeUnit(session);
    final async = ref.watch(myMoveRequestsProvider);

    return AppPageScaffold(
      title: 'Move Center',
      body: unit == null
          ? const EmptyState(
              title: 'No unit assigned',
              message: 'Select a unit before coordinating a move.',
              icon: CupertinoIcons.house,
            )
          : async.when(
              loading: () => const LoadingIndicator(message: 'Loading…'),
              error: (e, _) => ErrorState(
                message: e.toString(),
                onRetry: () => ref.invalidate(myMoveRequestsProvider),
              ),
              data: (items) {
                final workflowItems = items
                    .where((m) => m.moveType == _workflow)
                    .toList();

                return OperationalRefreshScrollView(
                  onRefresh: () async {
                    ref.invalidate(myMoveRequestsProvider);
                    await ref.read(myMoveRequestsProvider.future);
                  },
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          MoveWorkflowHeader(
                            workflow: _workflow,
                            onChanged: (value) =>
                                setState(() => _workflow = value),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          MoveSubmitWorkflowCard(
                            workflow: _workflow,
                            unitNumber: unit.unitNumber ?? '—',
                            requestedDateLabel: formatMoveDate(
                              _formatApiDate(_requestedDate),
                            ),
                            elevatorRequested: _elevator,
                            notesController: _notesController,
                            submitting: _submitting,
                            error: _error,
                            onPickDate: _pickDate,
                            onElevatorChanged: (value) =>
                                setState(() => _elevator = value),
                            onSubmit: () => _submit(unit.unitId),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Text(
                            _workflow == 'move_in'
                                ? 'Move-In requests'
                                : 'Move-Out requests',
                            style: AppTypography.label,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          if (workflowItems.isEmpty)
                            AppCard(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              child: Text(
                                'No ${_workflow == 'move_in' ? 'move-in' : 'move-out'} coordination requests yet.',
                                style: AppTypography.bodySm.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            )
                          else
                            ...workflowItems.map(
                              (move) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: MoveRequestWorkflowCard(
                                  move: move,
                                  onCancel:
                                      move.moveType == 'move_out' &&
                                          ![
                                            'completed',
                                            'cancelled',
                                          ].contains(move.status)
                                      ? () async {
                                          await ref
                                              .read(moveServiceProvider)
                                              .cancel(move.id);
                                          ref.invalidate(
                                            myMoveRequestsProvider,
                                          );
                                        }
                                      : null,
                                ),
                              ),
                            ),
                        ]),
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}
