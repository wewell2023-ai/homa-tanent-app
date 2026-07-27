class InventoryItemModel {
  InventoryItemModel({
    required this.id,
    required this.sku,
    required this.name,
    required this.category,
    required this.quantityOnHand,
    required this.minimumQuantity,
    this.description,
    this.locationName,
    this.stockStatus,
    this.reorderLevel,
    this.criticalLevel,
    this.isLowStock,
    this.isCriticalStock,
    this.isOutOfStock,
    this.unitCost,
    this.inventoryValue,
    this.assets = const [],
  });

  final String id;
  final String sku;
  final String name;
  final String category;
  final int quantityOnHand;
  final int minimumQuantity;
  final String? description;
  final String? locationName;
  final String? stockStatus;
  final int? reorderLevel;
  final int? criticalLevel;
  final bool? isLowStock;
  final bool? isCriticalStock;
  final bool? isOutOfStock;
  final double? unitCost;
  final double? inventoryValue;
  final List<InventoryLinkedAssetModel> assets;

  factory InventoryItemModel.fromJson(Map<String, dynamic> json) {
    return InventoryItemModel(
      id: json['id'] as String,
      sku: json['sku'] as String,
      name: json['name'] as String,
      category: json['category'] as String? ?? 'General',
      quantityOnHand: (json['quantity_on_hand'] ?? json['current_stock'] ?? 0) as int,
      minimumQuantity: (json['minimum_quantity'] ?? json['minimum_stock'] ?? json['reorder_point'] ?? 0) as int,
      description: json['description'] as String?,
      locationName: (json['location'] as Map<String, dynamic>?)?['name'] as String? ??
          json['storage_location'] as String?,
      stockStatus: json['stock_status'] as String?,
      reorderLevel: (json['reorder_level'] ?? json['reorder_point']) as int?,
      criticalLevel: json['critical_level'] as int?,
      isLowStock: json['is_low_stock'] as bool?,
      isCriticalStock: json['is_critical_stock'] as bool?,
      isOutOfStock: json['is_out_of_stock'] as bool?,
      unitCost: json['unit_cost'] == null ? null : double.tryParse('${json['unit_cost']}'),
      inventoryValue: json['inventory_value'] == null
          ? null
          : double.tryParse('${json['inventory_value']}'),
      assets: (json['assets'] as List<dynamic>? ?? [])
          .map((item) => InventoryLinkedAssetModel.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}

class InventoryLinkedAssetModel {
  InventoryLinkedAssetModel({
    required this.id,
    required this.name,
    this.assetCode,
    this.isRecommended = false,
  });

  final String id;
  final String name;
  final String? assetCode;
  final bool isRecommended;

  factory InventoryLinkedAssetModel.fromJson(Map<String, dynamic> json) {
    return InventoryLinkedAssetModel(
      id: json['id'] as String,
      name: json['name'] as String,
      assetCode: json['asset_code'] as String?,
      isRecommended: json['is_recommended'] == true,
    );
  }
}
