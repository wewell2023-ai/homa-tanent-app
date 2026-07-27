import 'package:flutter/cupertino.dart';
import 'package:building_management_app/design_system/design_tokens.dart';

/// Simple grid for uploads and thumbnails. Images are represented by local paths or network urls.
class UploadGrid extends StatelessWidget {
  final List<String> files;
  final void Function()? onAdd;
  final void Function(int)? onRemove;
  final int columns;

  const UploadGrid({
    Key? key,
    this.files = const [],
    this.onAdd,
    this.onRemove,
    this.columns = 3,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final items = files;
    final tileSize = 88.0;

    return SizedBox(
      height:
          tileSize * ((items.length + 1) / columns).ceil() + AppSpacing.medium,
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          crossAxisSpacing: AppSpacing.small,
          mainAxisSpacing: AppSpacing.small,
          childAspectRatio: 1,
        ),
        itemCount: items.length + 1,
        itemBuilder: (context, index) {
          if (index >= items.length) {
            // Add tile
            return GestureDetector(
              onTap: onAdd,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.neutral100,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppColors.neutral300),
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(CupertinoIcons.plus, size: 28),
                      SizedBox(height: 8),
                      Text('Add', style: TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
              ),
            );
          }

          final file = items[index];
          return Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: AppColors.neutral100,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  child: file.isEmpty
                      ? Center(
                          child: Icon(
                            CupertinoIcons.photo,
                            color: AppColors.neutral300,
                            size: 36,
                          ),
                        )
                      : Image.network(
                          file,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Center(
                            child: Icon(
                              CupertinoIcons.photo,
                              color: AppColors.neutral300,
                              size: 36,
                            ),
                          ),
                        ),
                ),
              ),
              Positioned(
                top: 6,
                right: 6,
                child: GestureDetector(
                  onTap: () => onRemove?.call(index),
                  child: Container(
                    decoration: BoxDecoration(
                      color: CupertinoColors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(6.0),
                      child: Icon(
                        CupertinoIcons.clear,
                        size: 14,
                        color: CupertinoColors.systemGrey,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
