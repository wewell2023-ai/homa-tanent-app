import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../../../core/debug/trace_ui_error.dart';
import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../models/move_models.dart';
import '../providers/move_provider.dart';
import '../utils/move_helpers.dart';

class MoveHomeCard extends ConsumerWidget {
  const MoveHomeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final movesAsync = ref.watch(myMoveRequestsProvider);

    return movesAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (error, stackTrace) {
        log401UiTrace('MoveHomeCard.moves', error, stackTrace: stackTrace);
        return const SizedBox.shrink();
      },
      data: (moves) {
        final move = primaryActiveMove(moves);
        if (move == null) return const SizedBox.shrink();
        return MovePremiumCard(
          move: move,
          onTap: () => context.push(RoutePaths.moves),
        );
      },
    );
  }
}

class MoveUnitCard extends ConsumerWidget {
  const MoveUnitCard({super.key, this.unitNumber});

  final String? unitNumber;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final movesAsync = ref.watch(myMoveRequestsProvider);

    return movesAsync.when(
      loading: () => const MovePremiumCardShell(
        child: Center(
          child: CupertinoActivityIndicator(color: CupertinoColors.white),
        ),
      ),
      error: (error, stackTrace) {
        log401UiTrace('MoveUnitCard.moves', error, stackTrace: stackTrace);
        return MovePremiumPromptCard(
          onTap: () => context.push(RoutePaths.moves),
        );
      },
      data: (moves) {
        final move = primaryActiveMove(moves, unitNumber: unitNumber);
        if (move == null) return const SizedBox.shrink();
        return MovePremiumCard(
          move: move,
          onTap: () => context.push(RoutePaths.moves),
        );
      },
    );
  }
}

class MovePremiumCardShell extends StatelessWidget {
  const MovePremiumCardShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFF7C4A03), Color(0xFFF59E0B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: child,
    );
  }
}

class MovePremiumPromptCard extends StatelessWidget {
  const MovePremiumPromptCard({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: MovePremiumCardShell(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Move Center',
              style: AppTypography.caption.copyWith(
                color: CupertinoColors.white.withValues(alpha: 0.72),
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  FontAwesomeIcons.truckMoving,
                  color: CupertinoColors.white,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Coordinate move-in or move-out',
                    style: AppTypography.title.copyWith(
                      color: CupertinoColors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              color: CupertinoColors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
              onPressed: onTap,
              child: const Text(
                'Open Move Center',
                style: TextStyle(
                  color: CupertinoColors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MovePremiumCard extends StatelessWidget {
  const MovePremiumCard({super.key, required this.move, required this.onTap});

  final ResidentMoveRequest move;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final progress = moveChecklistProgress(move.parsedChecklist);
    final dateLabel = formatMoveDate(move.scheduledDate ?? move.requestedDate);

    return GestureDetector(
      onTap: onTap,
      child: MovePremiumCardShell(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              moveHomeCardTitle(move),
              style: AppTypography.caption.copyWith(
                color: CupertinoColors.white.withValues(alpha: 0.72),
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  FontAwesomeIcons.truckMoving,
                  color: CupertinoColors.white,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    dateLabel,
                    style: AppTypography.title.copyWith(
                      color: CupertinoColors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                _MoveStatusPill(label: moveStatusLabel(move.status)),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Status: ${moveStatusLabel(move.status)}',
              style: AppTypography.caption.copyWith(
                color: CupertinoColors.white.withValues(alpha: 0.85),
                fontWeight: FontWeight.w600,
              ),
            ),
            if (progress.total > 0) ...[
              const SizedBox(height: 8),
              Text(
                'Checklist ${progress.completed}/${progress.total}',
                style: AppTypography.caption.copyWith(
                  color: CupertinoColors.white.withValues(alpha: 0.72),
                ),
              ),
            ],
            if (move.moveType == 'move_out' && move.hasOpenBlockers) ...[
              const SizedBox(height: 8),
              Text(
                'Action required before move-out',
                style: AppTypography.caption.copyWith(
                  color: CupertinoColors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 16),
            CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              color: CupertinoColors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
              onPressed: onTap,
              child: const Text(
                'Open Move Center',
                style: TextStyle(
                  color: CupertinoColors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoveStatusPill extends StatelessWidget {
  const _MoveStatusPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: CupertinoColors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label.toUpperCase(),
        style: AppTypography.caption.copyWith(
          color: CupertinoColors.white,
          fontWeight: FontWeight.w800,
          fontSize: 10,
        ),
      ),
    );
  }
}
