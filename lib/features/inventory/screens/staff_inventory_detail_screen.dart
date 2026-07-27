import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/design_system.dart';
import '../../../widgets/loading_indicator.dart';
import '../../../widgets/status_chip.dart';
import '../models/inventory_item.dart';
import '../services/inventory_service.dart';
import '../utils/inventory_stock.dart';

class StaffInventoryDetailScreen extends ConsumerStatefulWidget {
  const StaffInventoryDetailScreen({super.key, required this.itemId});

  final String itemId;

  @override
  ConsumerState<StaffInventoryDetailScreen> createState() =>
      _StaffInventoryDetailScreenState();
}

class _StaffInventoryDetailScreenState extends ConsumerState<StaffInventoryDetailScreen> {
  InventoryItemModel? _item;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final service = ref.read(inventoryServiceProvider);
      final item = await service.getById(widget.itemId);
      if (!mounted) return;
      setState(() {
        _item = item;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load inventory item.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('Inventory Item')),
      child: SafeArea(
        child: _loading
            ? const LoadingIndicator()
            : _error != null
                ? Center(child: Text(_error!))
                : _item == null
                    ? const Center(child: Text('Item not found'))
                    : ListView(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text(_item!.name, style: AppTypography.title)),
                              StatusChip(
                                status: inventoryStockStatusKey(_resolvedStatus()),
                                tone: inventoryStockStatusTone(_resolvedStatus()),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          ...[
                            _infoRow('SKU', _item!.sku),
                            _infoRow('Category', _item!.category),
                            _infoRow('Quantity on hand', '${_item!.quantityOnHand}'),
                            _infoRow('Reorder level', '${_item!.reorderLevel ?? _item!.minimumQuantity}'),
                            if ((_item!.criticalLevel ?? 0) > 0)
                              _infoRow('Critical level', '${_item!.criticalLevel}'),
                            _infoRow('Location', _item!.locationName),
                          ].whereType<Widget>(),
                          if (_item!.assets.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.lg),
                            Text('Linked assets', style: AppTypography.label),
                            const SizedBox(height: AppSpacing.sm),
                            ..._item!.assets.map(
                              (asset) => Padding(
                                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                                child: Text(
                                  '${asset.name}${asset.assetCode != null ? ' (${asset.assetCode})' : ''}',
                                  style: AppTypography.body,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.xl),
                          Text(
                            'Read-only view (S11.3)',
                            style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                          ),
                        ],
                      ),
      ),
    );
  }

  InventoryStockStatus _resolvedStatus() {
    final item = _item!;
    return inventoryStockStatus(
      stockStatus: item.stockStatus,
      isLowStock: item.isLowStock,
      isCriticalStock: item.isCriticalStock,
      isOutOfStock: item.isOutOfStock,
      quantityOnHand: item.quantityOnHand,
      reorderLevel: item.reorderLevel ?? item.minimumQuantity,
    );
  }

  Widget? _infoRow(String label, String? value) {
    if (value == null || value.isEmpty) return null;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(label, style: AppTypography.caption.copyWith(color: AppColors.textSecondary)),
          ),
          Expanded(child: Text(value, style: AppTypography.body)),
        ],
      ),
    );
  }
}
