class ContractorAssetModel {
  ContractorAssetModel({
    required this.id,
    required this.name,
    this.assetCode,
    this.location,
    this.status,
  });

  final String id;
  final String name;
  final String? assetCode;
  final String? location;
  final String? status;

  factory ContractorAssetModel.fromJson(Map<String, dynamic> json) {
    return ContractorAssetModel(
      id: json['id'] as String,
      name: json['name'] as String,
      assetCode: json['asset_code'] as String?,
      location: json['location'] as String?,
      status: json['status'] as String?,
    );
  }
}

class ContractorModel {
  ContractorModel({
    required this.id,
    required this.companyName,
    required this.category,
    required this.status,
    this.contactName,
    this.email,
    this.phone,
    this.emergencyPhone,
    this.address,
    this.insuranceExpiryDate,
    this.licenseExpiryDate,
    this.insuranceExpiringSoon = false,
    this.licenseExpiringSoon = false,
    this.assignedWorkOrdersCount = 0,
    this.associatedAssetsCount = 0,
    this.preferredAssets = const [],
  });

  final String id;
  final String companyName;
  final String category;
  final String status;
  final String? contactName;
  final String? email;
  final String? phone;
  final String? emergencyPhone;
  final String? address;
  final String? insuranceExpiryDate;
  final String? licenseExpiryDate;
  final bool insuranceExpiringSoon;
  final bool licenseExpiringSoon;
  final int assignedWorkOrdersCount;
  final int associatedAssetsCount;
  final List<ContractorAssetModel> preferredAssets;

  factory ContractorModel.fromJson(Map<String, dynamic> json) {
    final assets = json['preferred_assets'] as List<dynamic>? ?? [];

    return ContractorModel(
      id: json['id'] as String,
      companyName: json['company_name'] as String,
      category: json['category'] as String? ?? 'general',
      status: json['status'] as String? ?? 'active',
      contactName: json['contact_name'] as String?,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      emergencyPhone: json['emergency_phone'] as String?,
      address: json['address'] as String?,
      insuranceExpiryDate: json['insurance_expiry_date'] as String?,
      licenseExpiryDate: json['license_expiry_date'] as String?,
      insuranceExpiringSoon: json['insurance_expiring_soon'] == true,
      licenseExpiringSoon: json['license_expiring_soon'] == true,
      assignedWorkOrdersCount: (json['assigned_work_orders_count'] ?? 0) as int,
      associatedAssetsCount: (json['associated_assets_count'] ?? 0) as int,
      preferredAssets: assets
          .map((row) => ContractorAssetModel.fromJson(row as Map<String, dynamic>))
          .toList(),
    );
  }
}

String contractorCategoryLabel(String category) {
  return category.replaceAll('_', ' ').toUpperCase();
}

String contractorStatusLabel(String status) {
  return status.replaceAll('_', ' ').toUpperCase();
}
