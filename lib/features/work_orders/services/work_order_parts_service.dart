import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/dio_provider.dart';

final workOrderPartsServiceProvider = Provider<WorkOrderPartsService>((ref) {
  return WorkOrderPartsService(ref.watch(dioProvider));
});

class WorkOrderPartUsageModel {
  WorkOrderPartUsageModel({
    required this.id,
    required this.inventoryItemId,
    required this.quantity,
    required this.unitCost,
    required this.totalCost,
    this.partName,
    this.quantityOnHand,
  });

  final String id;
  final String inventoryItemId;
  final int quantity;
  final double unitCost;
  final double totalCost;
  final String? partName;
  final int? quantityOnHand;

  factory WorkOrderPartUsageModel.fromJson(Map<String, dynamic> json) {
    return WorkOrderPartUsageModel(
      id: json['id'] as String,
      inventoryItemId: json['inventory_item_id'] as String,
      quantity: (json['quantity'] ?? json['quantity_used'] ?? 0) as int,
      unitCost: double.tryParse('${json['unit_cost']}') ?? 0,
      totalCost: double.tryParse('${json['total_cost']}') ?? 0,
      partName: (json['inventory_item'] as Map<String, dynamic>?)?['name'] as String?,
      quantityOnHand: (json['inventory_item'] as Map<String, dynamic>?)?['quantity_on_hand'] as int?,
    );
  }
}

class WorkOrderPartsService {
  WorkOrderPartsService(this._dio);

  final Dio _dio;

  Future<List<WorkOrderPartUsageModel>> list(String workOrderId) async {
    final response = await _dio.get<Map<String, dynamic>>('/work-orders/$workOrderId/parts');
    final data = response.data?['data'] as List<dynamic>? ?? [];
    return data
        .map((row) => WorkOrderPartUsageModel.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  Future<WorkOrderPartUsageModel> consume({
    required String workOrderId,
    required String inventoryItemId,
    required int quantity,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/work-orders/$workOrderId/parts',
      data: {
        'inventory_item_id': inventoryItemId,
        'quantity': quantity,
      },
    );
    return WorkOrderPartUsageModel.fromJson(response.data?['data'] as Map<String, dynamic>);
  }

  Future<void> remove({
    required String workOrderId,
    required String usageId,
  }) async {
    await _dio.delete<void>('/work-orders/$workOrderId/parts/$usageId');
  }
}
