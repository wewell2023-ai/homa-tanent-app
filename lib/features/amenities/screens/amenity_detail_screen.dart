import 'package:flutter/cupertino.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../../../core/debug/trace_401.dart';
import '../../../core/debug/auth_debug.dart';
import '../services/amenities_service.dart';

final amenityDetailProvider = FutureProvider.autoDispose
    .family<BuildingAmenity, String>((ref, id) async {
      try {
        return await ref.read(amenitiesServiceProvider).getById(id);
      } on DioException catch (error, stackTrace) {
        logDioException(error, stackTrace);
        log401Trace('amenityDetailProvider', error, stackTrace: stackTrace);
        rethrow;
      }
    });

class AmenityDetailScreen extends ConsumerWidget {
  const AmenityDetailScreen({super.key, required this.amenityId});

  final String amenityId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final amenityAsync = ref.watch(amenityDetailProvider(amenityId));

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('Amenity')),
      child: SafeArea(
        child: amenityAsync.when(
          loading: () => const LoadingIndicator(message: 'Loading amenity…'),
          error: (e, _) => ErrorState(
            message: e.toString(),
            onRetry: () => ref.invalidate(amenityDetailProvider(amenityId)),
          ),
          data: (amenity) => ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              AppCard(
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: Icon(
                        amenityTypeIcon(amenity.type),
                        size: 28,
                        color: AppColors.accent,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            amenity.name,
                            style: AppTypography.headline.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            amenityTypeLabel(amenity.type),
                            style: AppTypography.body.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (amenity.description != null &&
                  amenity.description!.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  child: Text(
                    amenity.description!,
                    style: AppTypography.body.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Reservation rules',
                      style: AppTypography.title.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _RuleRow(
                      label: 'Hours',
                      value:
                          '${ReservationRules.formatTimeMinutes(amenity.rules.dailyStartMinutes)} – ${ReservationRules.formatTimeMinutes(amenity.rules.dailyEndMinutes)}',
                    ),
                    _RuleRow(
                      label: 'Max duration',
                      value: '${amenity.rules.maxDurationHours} hours',
                    ),
                    _RuleRow(
                      label: 'Book up to',
                      value: '${amenity.rules.advanceBookingDays} days ahead',
                    ),
                    _RuleRow(
                      label: 'Active limit',
                      value: '${amenity.rules.maxActiveReservations} bookings',
                    ),
                    if (amenity.rules.bufferMinutes > 0)
                      _RuleRow(
                        label: 'Buffer',
                        value: '${amenity.rules.bufferMinutes} min between',
                      ),
                    if (amenity.rules.oneBookingPerDay)
                      const _RuleRow(
                        label: 'Daily limit',
                        value: 'One booking per day',
                      ),
                    if (amenity.rules.requiresApproval)
                      const _RuleRow(
                        label: 'Approval',
                        value: 'Manager approval required',
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: 'Book this amenity',
                onPressed: amenity.isReservable
                    ? () => context.push('/amenities/$amenityId/book')
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RuleRow extends StatelessWidget {
  const _RuleRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTypography.bodySm.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Text(
            value,
            style: AppTypography.bodySm.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
