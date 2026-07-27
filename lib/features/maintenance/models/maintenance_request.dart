class MaintenanceRequest {
  const MaintenanceRequest({
    required this.id,
    required this.buildingId,
    required this.scope,
    required this.visibility,
    required this.source,
    required this.category,
    required this.priority,
    required this.status,
    required this.title,
    required this.description,
    required this.requestedAt,
    required this.events,
    this.unitId,
    this.assetId,
    this.workOrderId,
    this.triageStatus,
    this.asset,
    this.residentUserId,
    this.unitNumber,
    this.assignedStaffName,
    this.attachments = const [],
    this.confirmedAt,
    this.publishedAt,
    this.resolvedAt,
    this.assignedAt,
  });

  final String id;
  final String buildingId;
  final String scope;
  final String visibility;
  final String source;
  final String? unitId;
  final String? assetId;
  final String? workOrderId;
  final String? triageStatus;
  final MaintenanceRequestAsset? asset;
  final String? residentUserId;
  final String? unitNumber;
  final String category;
  final String priority;
  final String status;
  final String title;
  final String description;
  final String requestedAt;
  final String? assignedStaffName;
  final String? assignedAt;
  final String? confirmedAt;
  final String? publishedAt;
  final String? resolvedAt;
  final List<MaintenanceEvent> events;
  final List<MaintenanceAttachment> attachments;

  factory MaintenanceRequest.fromJson(Map<String, dynamic> json) {
    final unit = json['unit'] as Map<String, dynamic>?;
    final assetJson = json['asset'] as Map<String, dynamic>?;
    final assigned = json['assigned_staff'] as Map<String, dynamic>?;
    final assignedUser = assigned?['user'] as Map<String, dynamic>?;
    final attachments = json['attachments'] as List<dynamic>? ?? [];
    final unitId = json['unit_id'] as String?;
    final rawScope = json['scope'] as String?;
    final derivedScope = rawScope ?? (unitId != null ? 'unit' : 'building');
    final eventsJson = json['events'] as List<dynamic>? ?? const [];

    return MaintenanceRequest(
      id: json['id'] as String,
      buildingId: json['building_id'] as String,
      scope: derivedScope,
      visibility: json['visibility'] as String? ?? 'private',
      source: json['source'] as String? ?? 'resident',
      unitId: unitId,
      assetId: json['asset_id'] as String?,
      workOrderId: json['work_order_id'] as String?,
      triageStatus: json['triage_status'] as String?,
      asset: assetJson == null
          ? null
          : MaintenanceRequestAsset.fromJson(assetJson),
      residentUserId: json['resident_user_id']?.toString(),
      unitNumber: unit?['unit_number'] as String?,
      category: json['category'] as String,
      priority: json['priority'] as String,
      status: json['status'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      requestedAt:
          json['requested_at'] as String? ?? json['created_at'] as String,
      assignedStaffName: assignedUser?['name'] as String?,
      assignedAt: json['assigned_at'] as String?,
      confirmedAt: json['confirmed_at'] as String?,
      publishedAt: json['published_at'] as String?,
      resolvedAt: json['resolved_at'] as String?,
      events: eventsJson
          .whereType<Map<String, dynamic>>()
          .map(MaintenanceEvent.fromJson)
          .toList(),
      attachments: attachments
          .map((e) => MaintenanceAttachment.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class MaintenanceRequestAsset {
  const MaintenanceRequestAsset({
    required this.id,
    required this.name,
    this.assetCode,
    this.location,
    this.category,
  });

  final String id;
  final String name;
  final String? assetCode;
  final String? location;
  final String? category;

  factory MaintenanceRequestAsset.fromJson(Map<String, dynamic> json) {
    return MaintenanceRequestAsset(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'Asset',
      assetCode: json['asset_code'] as String?,
      location: json['location'] as String?,
      category: json['category'] as String?,
    );
  }
}

class MaintenanceRequestCreateModel {
  const MaintenanceRequestCreateModel({
    required this.buildingId,
    required this.scope,
    required this.category,
    required this.priority,
    required this.title,
    required this.description,
    this.unitId,
    this.assetId,
    this.attachments,
  });

  final String buildingId;
  final String scope;
  final String category;
  final String priority;
  final String title;
  final String description;
  final String? unitId;
  final String? assetId;
  final List<Map<String, dynamic>>? attachments;

  Map<String, dynamic> toJson() {
    return {
      'building_id': buildingId,
      'scope': scope,
      'unit_id': scope == 'unit' ? unitId : null,
      'asset_id': scope == 'asset' ? assetId : null,
      'category': category,
      'priority': priority,
      'title': title,
      'description': description,
      if (attachments != null && attachments!.isNotEmpty)
        'attachments': attachments,
    };
  }
}

class MaintenanceAttachment {
  const MaintenanceAttachment({
    required this.id,
    required this.fileUrl,
    this.fileType,
  });

  final String id;
  final String fileUrl;
  final String? fileType;

  factory MaintenanceAttachment.fromJson(Map<String, dynamic> json) {
    return MaintenanceAttachment(
      id: json['id'] as String,
      fileUrl: json['file_url'] as String,
      fileType: json['file_type'] as String?,
    );
  }
}

class MaintenanceEvent {
  const MaintenanceEvent({
    required this.id,
    required this.type,
    this.message,
    this.createdAt,
  });

  final String id;
  final String type;
  final String? message;
  final String? createdAt;

  factory MaintenanceEvent.fromJson(Map<String, dynamic> json) {
    return MaintenanceEvent(
      id: json['id'] as String,
      type: json['type'] as String? ?? '',
      message: json['message'] as String?,
      createdAt: json['created_at'] as String?,
    );
  }
}
