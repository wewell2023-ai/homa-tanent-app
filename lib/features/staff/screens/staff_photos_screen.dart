import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/design_system.dart';
import '../../../widgets/loading_indicator.dart';
import '../services/staff_photo_service.dart';

final staffAllPhotosProvider = FutureProvider.autoDispose((ref) {
  return ref.read(staffPhotoServiceProvider).allPhotos();
});

class StaffPhotosScreen extends ConsumerWidget {
  const StaffPhotosScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photosAsync = ref.watch(staffAllPhotosProvider);

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('Field photos')),
      child: SafeArea(
        child: photosAsync.when(
          loading: () => const LoadingIndicator(variant: LoadingVariant.skeletonList),
          error: (e, _) => Center(child: Text(e.toString())),
          data: (photos) {
            if (photos.isEmpty) {
              return const Center(child: Text('No field photos yet'));
            }
            return ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.lg),
              itemCount: photos.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, index) {
                final photo = photos[index];
                return Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(
                        File(photo.localPath),
                        width: 64,
                        height: 64,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(photo.phase.label, style: AppTypography.label),
                          Text(
                            '${photo.taskKind.label} · ${photo.taskId}',
                            style: AppTypography.caption,
                          ),
                          Text(
                            photo.uploadState.name,
                            style: AppTypography.caption.copyWith(
                              color: photo.uploadState.name == 'uploaded'
                                  ? AppColors.success
                                  : AppColors.warning,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}
