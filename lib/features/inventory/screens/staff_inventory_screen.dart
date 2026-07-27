import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../../../widgets/status_chip.dart';
import '../models/inventory_item.dart';
import '../services/inventory_service.dart';
import '../utils/inventory_stock.dart';

class StaffInventoryScreen extends ConsumerStatefulWidget {
  const StaffInventoryScreen({super.key});

  @override
  ConsumerState<StaffInventoryScreen> createState() => _StaffInventoryScreenState();
}

class _StaffInventoryScreenState extends ConsumerState<StaffInventoryScreen> {
  final _searchController = TextEditingController();
  List<InventoryItemModel> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load([String? search]) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final service = ref.read(inventoryServiceProvider);
      final items = await service.list(search: search);
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load inventory.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Inventory'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => context.push('/staff/inventory/alerts'),
          child: const Icon(CupertinoIcons.exclamationmark_triangle),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: CupertinoSearchTextField(
                controller: _searchController,
                placeholder: 'Search parts',
                onSubmitted: _load,
              ),
            ),
            Expanded(
              child: _loading
                  ? const LoadingIndicator()
                  : _error != null
                      ? ErrorState(message: _error!, onRetry: () => _load())
                      : _items.isEmpty
                          ? const Center(child: Text('No inventory items found'))
                          : ListView.separated(
                              itemCount: _items.length,
                              separatorBuilder: (_, index) => const SizedBox(height: AppSpacing.xs),
                              itemBuilder: (context, index) {
                                final item = _items[index];
                                final status = inventoryStockStatus(
                                  stockStatus: item.stockStatus,
                                  isLowStock: item.isLowStock,
                                  isCriticalStock: item.isCriticalStock,
                                  isOutOfStock: item.isOutOfStock,
                                  quantityOnHand: item.quantityOnHand,
                                  reorderLevel: item.reorderLevel ?? item.minimumQuantity,
                                );
                                return CupertinoButton(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                    vertical: AppSpacing.sm,
                                  ),
                                  onPressed: () => context.push('/staff/inventory/${item.id}'),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(item.name, style: AppTypography.label),
                                            Text(
                                              '${item.sku} · ${item.quantityOnHand} on hand',
                                              style: AppTypography.caption.copyWith(
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (status != InventoryStockStatus.healthy)
                                        Padding(
                                          padding: const EdgeInsets.only(right: AppSpacing.sm),
                                          child: StatusChip(
                                            status: inventoryStockStatusKey(status),
                                            tone: inventoryStockStatusTone(status),
                                          ),
                                        ),
                                      const Icon(CupertinoIcons.chevron_right, size: 16),
                                    ],
                                  ),
                                );
                              },
                            ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Text(
                'Read-only view (S11.3)',
                style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
