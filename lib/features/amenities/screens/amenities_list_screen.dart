import 'package:flutter/cupertino.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/utils/property_access.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../../../core/debug/trace_401.dart';
import '../../../core/debug/auth_debug.dart';
import '../services/amenities_service.dart';

final amenitiesListProvider = FutureProvider.autoDispose<List<BuildingAmenity>>(
  (ref) async {
    try {
      return await ref.read(amenitiesServiceProvider).list();
    } on DioException catch (error, stackTrace) {
      logDioException(error, stackTrace);
      log401Trace('amenitiesListProvider', error, stackTrace: stackTrace);
      rethrow;
    }
  },
);

class AmenitiesListScreen extends ConsumerWidget {
  const AmenitiesListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = PropertyAccess.fromSession(
      session: ref.watch(authProvider).resident,
    );
    if (!access.canReserveAmenities) {
      return const CupertinoPageScaffold(
        navigationBar: CupertinoNavigationBar(middle: Text('Amenities')),
        child: SafeArea(
          child: EmptyState(
            title: 'Amenities unavailable',
            message:
                'Your building has not enabled amenity reservations for this occupancy.',
            icon: CupertinoIcons.building_2_fill,
          ),
        ),
      );
    }

    final amenitiesAsync = ref.watch(amenitiesListProvider);

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Amenities'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => context.push(RoutePaths.myReservations),
          child: const Text('My bookings'),
        ),
      ),
      child: SafeArea(
        child: amenitiesAsync.when(
          loading: () => const LoadingIndicator(message: 'Loading amenities…'),
          error: (e, _) => ErrorState(
            message: e.toString(),
            onRetry: () => ref.invalidate(amenitiesListProvider),
          ),
          data: (amenities) {
            final reservable = amenities
                .where((a) => a.isActive && a.isReservable)
                .toList();

            return ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                const _GuestSuiteBookingCard(),
                const SizedBox(height: AppSpacing.sm),
                if (reservable.isEmpty)
                  const EmptyState(
                    title: 'No other amenities available',
                    message:
                        'Your building has not set up additional reservable amenities yet.',
                    icon: CupertinoIcons.building_2_fill,
                  )
                else
                  ...reservable.map(
                    (amenity) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: AppCard(
                        onTap: () => context.push('/amenities/${amenity.id}'),
                        child: Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: AppColors.accent.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.md,
                                ),
                              ),
                              child: Icon(
                                amenityTypeIcon(amenity.type),
                                color: AppColors.accent,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    amenity.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    amenityTypeLabel(amenity.type),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  if (amenity.rules.requiresApproval)
                                    const Text(
                                      'Requires manager approval',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.warning,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const Icon(
                              CupertinoIcons.chevron_right,
                              color: AppColors.textSecondary,
                            ),
                          ],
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

class _GuestSuiteBookingCard extends StatelessWidget {
  const _GuestSuiteBookingCard();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => context.push(RoutePaths.guestSuites),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFF4F8FFB).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Icon(
              FontAwesomeIcons.bed,
              color: Color(0xFF4F8FFB),
              size: 22,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Guest suite',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'Reserve an overnight stay for guests',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            CupertinoIcons.chevron_right,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}
