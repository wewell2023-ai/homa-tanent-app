import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../../../widgets/status_chip.dart';
import '../services/inventory_service.dart';
import '../utils/inventory_stock.dart';

class StaffInventoryAlertsScreen extends ConsumerStatefulWidget {
  const StaffInventoryAlertsScreen({super.key});

  @override
  ConsumerState<StaffInventoryAlertsScreen> createState() => _StaffInventoryAlertsScreenState();
}

class _StaffInventoryAlertsScreenState extends ConsumerState<StaffInventoryAlertsScreen> {
  InventoryAlertsSummary? _alerts;
  bool _loading = true;
  String? _error;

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
      final summary = await ref.read(inventoryServiceProvider).alerts();
      if (!mounted) return;
      setState(() {
        _alerts = summary;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load inventory alerts.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('Inventory Alerts')),
      child: SafeArea(
        child: _loading
            ? const LoadingIndicator()
            : _error != null
                ? ErrorState(message: _error!, onRetry: _load)
                : _alerts == null
                    ? const Center(child: Text('No alerts available'))
                    : ListView(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        children: [
                          _summaryRow('Low stock', _alerts!.lowStock),
                          _summaryRow('Critical', _alerts!.criticalStock),
                          _summaryRow('Out of stock', _alerts!.outOfStock),
                          const SizedBox(height: AppSpacing.lg),
                          _section('Out of stock', _alerts!.outOfStockItems),
                          _section('Critical stock', _alerts!.criticalStockItems),
                          _section('Low stock', _alerts!.lowStockItems),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'Read-only alerts (S11.3)',
                            style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                          ),
                        ],
                      ),
      ),
    );
  }

  Widget _summaryRow(String label, int count) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTypography.body),
          Text('$count', style: AppTypography.label),
        ],
      ),
    );
  }

  Widget _section(String title, List<InventoryAlertItemModel> items) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTypography.label),
        const SizedBox(height: AppSpacing.sm),
        ...items.map((item) {
          final status = inventoryStockStatus(stockStatus: item.status, quantityOnHand: item.quantityOnHand);
          return CupertinoButton(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            onPressed: () => context.push('/staff/inventory/${item.id}'),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.name, style: AppTypography.body),
                      Text(
                        '${item.quantityOnHand} on hand · reorder ${item.reorderLevel}',
                        style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                StatusChip(
                  status: inventoryStockStatusKey(status),
                  tone: inventoryStockStatusTone(status),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}
