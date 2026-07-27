class AssetDocumentSummary {
  const AssetDocumentSummary({
    required this.id,
    required this.fileName,
    required this.documentType,
    this.downloadUrl,
  });

  final String id;
  final String fileName;
  final String documentType;
  final String? downloadUrl;

  factory AssetDocumentSummary.fromJson(Map<String, dynamic> json) {
    return AssetDocumentSummary(
      id: json['id'] as String,
      fileName: json['file_name'] as String? ?? 'Document',
      documentType: json['document_type'] as String? ?? 'other',
      downloadUrl: json['download_url'] as String?,
    );
  }
}

class AssetDetailModel {
  const AssetDetailModel({
    required this.id,
    required this.name,
    required this.assetCode,
    required this.category,
    this.location,
    this.manufacturer,
    this.modelNumber,
    this.serialNumber,
    this.status = 'active',
    this.warrantyExpiry,
    this.commissionDate,
    this.notes,
    this.documents = const [],
    this.openWorkOrders = 0,
  });

  final String id;
  final String name;
  final String assetCode;
  final String category;
  final String? location;
  final String? manufacturer;
  final String? modelNumber;
  final String? serialNumber;
  final String status;
  final String? warrantyExpiry;
  final String? commissionDate;
  final String? notes;
  final List<AssetDocumentSummary> documents;
  final int openWorkOrders;

  factory AssetDetailModel.fromJson(Map<String, dynamic> json) {
    final docs = json['documents'] as List<dynamic>? ?? [];
    return AssetDetailModel(
      id: json['id'] as String,
      name: json['name'] as String,
      assetCode: json['asset_code'] as String,
      category: json['category'] as String,
      location: json['location'] as String?,
      manufacturer: json['manufacturer'] as String?,
      modelNumber: json['model_number'] as String?,
      serialNumber: json['serial_number'] as String?,
      status: json['status'] as String? ?? 'active',
      warrantyExpiry: json['warranty_expiry'] as String?,
      commissionDate: json['commission_date'] as String?,
      notes: json['notes'] as String?,
      documents: docs
          .map((e) => AssetDocumentSummary.fromJson(e as Map<String, dynamic>))
          .toList(),
      openWorkOrders: (json['relationships']?['open_work_orders'] as int?) ?? 0,
    );
  }
}
