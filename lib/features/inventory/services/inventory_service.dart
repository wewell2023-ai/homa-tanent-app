import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/dio_provider.dart';
import '../models/inventory_item.dart';

final inventoryServiceProvider = Provider<InventoryService>((ref) {
  return InventoryService(ref.watch(dioProvider));
});

class InventoryAlertsSummary {
  InventoryAlertsSummary({
    required this.healthy,
    required this.lowStock,
    required this.criticalStock,
    required this.outOfStock,
    required this.lowStockItems,
    required this.criticalStockItems,
    required this.outOfStockItems,
  });

  final int healthy;
  final int lowStock;
  final int criticalStock;
  final int outOfStock;
  final List<InventoryAlertItemModel> lowStockItems;
  final List<InventoryAlertItemModel> criticalStockItems;
  final List<InventoryAlertItemModel> outOfStockItems;

  factory InventoryAlertsSummary.fromJson(Map<String, dynamic> json) {
    final alerts = json['alerts'] as Map<String, dynamic>? ?? {};
    return InventoryAlertsSummary(
      healthy: (json['summary']?['healthy'] ?? 0) as int,
      lowStock: (json['summary']?['low_stock'] ?? 0) as int,
      criticalStock: (json['summary']?['critical_stock'] ?? 0) as int,
      outOfStock: (json['summary']?['out_of_stock'] ?? 0) as int,
      lowStockItems: _parseAlerts(alerts['low_stock']),
      criticalStockItems: _parseAlerts(alerts['critical_stock']),
      outOfStockItems: _parseAlerts(alerts['out_of_stock']),
    );
  }

  static List<InventoryAlertItemModel> _parseAlerts(dynamic value) {
    return (value as List<dynamic>? ?? [])
        .map((row) => InventoryAlertItemModel.fromJson(row as Map<String, dynamic>))
        .toList();
  }
}

class InventoryAlertItemModel {
  InventoryAlertItemModel({
    required this.id,
    required this.name,
    required this.sku,
    required this.status,
    required this.quantityOnHand,
    required this.reorderLevel,
  });

  final String id;
  final String name;
  final String sku;
  final String status;
  final int quantityOnHand;
  final int reorderLevel;

  factory InventoryAlertItemModel.fromJson(Map<String, dynamic> json) {
    return InventoryAlertItemModel(
      id: json['id'] as String,
      name: json['name'] as String,
      sku: json['sku'] as String? ?? '',
      status: json['status'] as String? ?? 'low_stock',
      quantityOnHand: (json['quantity_on_hand'] ?? 0) as int,
      reorderLevel: (json['reorder_level'] ?? 0) as int,
    );
  }
}

class InventoryService {
  InventoryService(this._dio);

  final Dio _dio;

  Future<List<InventoryItemModel>> list({String? search}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/inventory/items',
      queryParameters: {
        'status': 'active',
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
    );
    final data = response.data?['data'] as List<dynamic>? ?? [];
    return data
        .map((item) => InventoryItemModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<InventoryItemModel> getById(String id) async {
    final response = await _dio.get<Map<String, dynamic>>('/inventory/items/$id');
    final data = response.data?['data'] as Map<String, dynamic>? ?? {};
    return InventoryItemModel.fromJson(data);
  }

  Future<InventoryAlertsSummary> alerts() async {
    final response = await _dio.get<Map<String, dynamic>>('/inventory/items/alerts');
    return InventoryAlertsSummary.fromJson(response.data?['data'] as Map<String, dynamic>? ?? {});
  }
}
