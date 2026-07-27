import '../../../design_system/design_system.dart';

enum InventoryStockStatus {
  healthy,
  lowStock,
  criticalStock,
  outOfStock,
}

InventoryStockStatus inventoryStockStatus({
  String? stockStatus,
  bool? isLowStock,
  bool? isCriticalStock,
  bool? isOutOfStock,
  int? quantityOnHand,
  int? reorderLevel,
}) {
  final normalized = stockStatus?.toLowerCase();
  if (normalized == 'out_of_stock' || isOutOfStock == true || quantityOnHand == 0) {
    return InventoryStockStatus.outOfStock;
  }
  if (normalized == 'critical_stock' || isCriticalStock == true) {
    return InventoryStockStatus.criticalStock;
  }
  if (normalized == 'low_stock' || isLowStock == true) {
    return InventoryStockStatus.lowStock;
  }
  if (normalized == 'healthy' || normalized == 'in_stock') {
    return InventoryStockStatus.healthy;
  }
  if (reorderLevel != null && quantityOnHand != null && quantityOnHand <= reorderLevel) {
    return InventoryStockStatus.lowStock;
  }
  return InventoryStockStatus.healthy;
}

String inventoryStockStatusLabel(InventoryStockStatus status) {
  return switch (status) {
    InventoryStockStatus.healthy => 'Healthy',
    InventoryStockStatus.lowStock => 'Low stock',
    InventoryStockStatus.criticalStock => 'Critical stock',
    InventoryStockStatus.outOfStock => 'Out of stock',
  };
}

StatusTone inventoryStockStatusTone(InventoryStockStatus status) {
  return switch (status) {
    InventoryStockStatus.healthy => StatusTone.success,
    InventoryStockStatus.lowStock => StatusTone.warning,
    InventoryStockStatus.criticalStock => StatusTone.urgent,
    InventoryStockStatus.outOfStock => StatusTone.error,
  };
}

String inventoryStockStatusKey(InventoryStockStatus status) {
  return switch (status) {
    InventoryStockStatus.healthy => 'healthy',
    InventoryStockStatus.lowStock => 'low_stock',
    InventoryStockStatus.criticalStock => 'critical_stock',
    InventoryStockStatus.outOfStock => 'out_of_stock',
  };
}
