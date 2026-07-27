import 'package:flutter/cupertino.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/cache/operational_cache.dart';
import '../../../core/cache/operational_fetch.dart';
import '../../../core/cache/stale_data_provider.dart';
import '../../../core/operational_feedback.dart';
import '../../../design_system/design_system.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/client_search_field.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../../../widgets/operational_empty_states.dart';
import '../../../widgets/operational_refresh.dart';
import '../../../widgets/stale_data_banner.dart';
import '../../../core/debug/trace_401.dart';
import '../../../core/debug/auth_debug.dart';
import '../../../services/api/dio_provider.dart';
import '../../../routes/route_paths.dart';
import '../services/amenities_service.dart';

final myReservationsProvider =
    FutureProvider.autoDispose<List<AmenityReservation>>((ref) async {
      final dio = ref.watch(dioProvider);
      try {
        return await fetchOperationalList(
          ref: ref,
          cacheKey: OperationalCacheKeys.reservations,
          fetchMaps: () async {
            final response = await dio.get<Map<String, dynamic>>(
              '/amenity-reservations/my',
            );
            final data = response.data?['data'];
            if (data is! List) return [];
            return data.cast<Map<String, dynamic>>();
          },
          parse: AmenityReservation.fromJson,
        );
      } on DioException catch (error, stackTrace) {
        logDioException(error, stackTrace);
        log401Trace('myReservationsProvider', error, stackTrace: stackTrace);
        rethrow;
      }
    });

class MyReservationsScreen extends ConsumerStatefulWidget {
  const MyReservationsScreen({super.key});

  @override
  ConsumerState<MyReservationsScreen> createState() =>
      _MyReservationsScreenState();
}

class _MyReservationsScreenState extends ConsumerState<MyReservationsScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(myReservationsProvider);
    await ref.read(myReservationsProvider.future);
  }

  @override
  Widget build(BuildContext context) {
    final reservationsAsync = ref.watch(myReservationsProvider);
    final isStale = ref
        .watch(staleDataFlagsProvider)
        .contains(OperationalCacheKeys.reservations);

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('My reservations'),
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => context.pop(),
          child: const Icon(CupertinoIcons.back, size: 22),
        ),
      ),
      child: SafeArea(
        child: reservationsAsync.when(
          loading: () => const LoadingIndicator(
            variant: LoadingVariant.skeletonList,
            skeletonRows: 4,
          ),
          error: (e, _) => ErrorState(
            message: operationalErrorMessage(e, showingStale: isStale),
            onRetry: () => ref.invalidate(myReservationsProvider),
          ),
          data: (reservations) {
            final filtered = reservations.filterByQuery(_searchQuery, [
              (r) => r.displayAmenityName,
              (r) => r.status,
              (r) => formatReservationRange(r.startsAt, r.endsAt),
            ]);

            return Column(
              children: [
                if (isStale) const StaleDataBanner(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.md,
                    0,
                  ),
                  child: ClientSearchField(
                    controller: _searchController,
                    placeholder: 'Search bookings…',
                    onChanged: (v) => setState(() => _searchQuery = v),
                  ),
                ),
                Expanded(
                  child: OperationalRefreshScrollView(
                    pageStorageKey: const PageStorageKey('my_reservations'),
                    onRefresh: _refresh,
                    slivers: [
                      if (filtered.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: _searchQuery.isEmpty
                              ? _ReservationsEmptyState(
                                  onGoHome: () => context.go(RoutePaths.home),
                                )
                              : OperationalEmptyStates.searchNoResults(),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          sliver: SliverList.builder(
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final reservation = filtered[index];
                              return Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.sm,
                                ),
                                child: _ReservationCard(
                                  reservation: reservation,
                                  onEdit: reservation.isCancellable
                                      ? () {
                                          context.push(
                                            RoutePaths.editReservationPath(
                                              reservation.id,
                                            ),
                                            extra: reservation,
                                          );
                                        }
                                      : null,
                                  onCancel: reservation.isCancellable
                                      ? () async {
                                          try {
                                            await ref
                                                .read(amenitiesServiceProvider)
                                                .cancel(reservation.id);
                                            ref.invalidate(
                                              myReservationsProvider,
                                            );
                                            if (context.mounted) {
                                              OperationalFeedback.success(
                                                ref,
                                                'Reservation cancelled',
                                              );
                                            }
                                          } catch (e) {
                                            if (e is DioException) logDioException(e);
                                            if (context.mounted) {
                                              OperationalFeedback.neutral(
                                                ref,
                                                e is DioException
                                                    ? mapDioException(e).message
                                                    : 'Could not cancel reservation. Try again.',
                                              );
                                            }
                                          }
                                        }
                                      : null,
                                ),
                              );
                            },
                          ),
                        ),
                    ],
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

class _ReservationCard extends StatelessWidget {
  const _ReservationCard({
    required this.reservation,
    required this.onEdit,
    required this.onCancel,
  });

  final AmenityReservation reservation;
  final VoidCallback? onEdit;
  final Future<void> Function()? onCancel;

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(reservation.status);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  amenityTypeIcon(reservation.displayAmenityType),
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reservation.displayAmenityName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatReservationDate(reservation.startsAt),
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              _StatusChip(
                label: reservationStatusLabel(reservation.status),
                color: statusColor,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _DetailRow(
            icon: CupertinoIcons.calendar,
            label: 'Start time',
            value: formatReservationTime(reservation.startsAt),
          ),
          const SizedBox(height: 8),
          _DetailRow(
            icon: CupertinoIcons.clock,
            label: 'End time',
            value: formatReservationTime(reservation.endsAt),
          ),
          if (reservation.reservedBy != null) ...[
            const SizedBox(height: 8),
            _DetailRow(
              icon: CupertinoIcons.person_fill,
              label: 'Reserved by',
              value: reservation.reservedBy!.name,
            ),
          ],
          if ((reservation.notes ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            _DetailRow(
              icon: CupertinoIcons.text_quote,
              label: 'Notes',
              value: reservation.notes!.trim(),
              maxLines: 3,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              if (onEdit != null) ...[
                CupertinoButton(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  minimumSize: Size.zero,
                  color: AppColors.accent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(999),
                  onPressed: onEdit,
                  child: const Text(
                    'Change date',
                    style: TextStyle(
                      color: AppColors.accent,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
              if (onCancel != null) ...[
                const SizedBox(width: AppSpacing.sm),
                CupertinoButton(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  minimumSize: Size.zero,
                  color: AppColors.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(999),
                  onPressed: () async {
                    await onCancel!();
                  },
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      color: AppColors.error,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.maxLines = 2,
  });

  final IconData icon;
  final String label;
  final String value;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 8),
        SizedBox(
          width: 78,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            value,
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textPrimary,
              height: 1.3,
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

Color _statusColor(String status) {
  return switch (status) {
    'pending' => AppColors.warning,
    'approved' || 'confirmed' => AppColors.success,
    'cancelled' || 'rejected' => AppColors.textSecondary,
    'completed' => AppColors.accent,
    _ => AppColors.textSecondary,
  };
}

class _ReservationsEmptyState extends StatelessWidget {
  const _ReservationsEmptyState({required this.onGoHome});

  final VoidCallback onGoHome;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: AppCard(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  CupertinoIcons.calendar_badge_plus,
                  size: 42,
                  color: AppColors.accent,
                ),
                const SizedBox(height: AppSpacing.sm),
                const Text(
                  'No active reservations yet',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: AppSpacing.xs),
                const Text(
                  'Book an amenity to see your upcoming reservations here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                CupertinoButton.filled(
                  onPressed: onGoHome,
                  child: const Text('Back'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String formatReservationRange(String startsAt, String endsAt) {
  final start = DateTime.tryParse(startsAt)?.toLocal();
  final end = DateTime.tryParse(endsAt)?.toLocal();
  if (start == null || end == null) return '$startsAt – $endsAt';
  return '${start.month}/${start.day}/${start.year} · '
      '${start.hour}:${start.minute.toString().padLeft(2, '0')} – '
      '${end.hour}:${end.minute.toString().padLeft(2, '0')}';
}

String formatReservationTime(String value) {
  final date = DateTime.tryParse(value)?.toLocal();
  if (date == null) return value;
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  final period = date.hour >= 12 ? 'PM' : 'AM';
  return minute == '00' ? '$hour $period' : '$hour:$minute $period';
}

String formatReservationDate(String value) {
  final date = DateTime.tryParse(value)?.toLocal();
  if (date == null) return value;
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[date.month - 1]} ${date.day}, ${date.year}';
}
