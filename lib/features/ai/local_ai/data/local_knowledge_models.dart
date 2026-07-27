import 'dart:convert';

Map<String, dynamic> _mapOf(dynamic value) {
  if (value is Map<String, dynamic>) {
    return Map<String, dynamic>.from(value);
  }
  if (value is Map) {
    return Map<String, dynamic>.from(value);
  }
  return <String, dynamic>{};
}

List<String> _stringList(dynamic value) {
  if (value is List) {
    return value.map((item) => item.toString()).toList();
  }
  return const [];
}

List<double> _doubleList(dynamic value) {
  if (value is List) {
    return value
        .map(
          (item) => switch (item) {
            num number => number.toDouble(),
            _ => double.tryParse(item.toString()),
          },
        )
        .whereType<double>()
        .toList();
  }
  return const [];
}

DateTime? _dateTime(dynamic value) {
  if (value is DateTime) return value;
  if (value is String && value.trim().isNotEmpty) {
    return DateTime.tryParse(value);
  }
  return null;
}

Map<String, dynamic> _metadata(
  Map<String, dynamic> json,
  Set<String> knownKeys,
) {
  final metadata = <String, dynamic>{};
  for (final entry in json.entries) {
    if (!knownKeys.contains(entry.key)) {
      metadata[entry.key] = entry.value;
    }
  }
  final explicit = json['metadata'];
  if (explicit is Map) {
    metadata.addAll(Map<String, dynamic>.from(explicit));
  }
  return metadata;
}

Map<String, dynamic> _jsonOrNull(Map<String, dynamic>? value) {
  return value == null ? <String, dynamic>{} : Map<String, dynamic>.from(value);
}

class LocalKnowledgePack {
  const LocalKnowledgePack({
    required this.version,
    required this.scope,
    required this.permissions,
    required this.building,
    required this.resident,
    required this.knowledge,
    required this.sync,
    required this.generatedAt,
    this.metadata = const {},
  });

  final String version;
  final LocalKnowledgeScope scope;
  final LocalKnowledgePermissions permissions;
  final LocalBuildingInfo building;
  final LocalResidentInfo resident;
  final LocalKnowledgeSection knowledge;
  final LocalSyncInfo sync;
  final DateTime? generatedAt;
  final Map<String, dynamic> metadata;

  factory LocalKnowledgePack.fromJson(Map<String, dynamic> json) {
    return LocalKnowledgePack(
      version: json['version']?.toString() ?? '',
      generatedAt: _dateTime(json['generated_at']),
      scope: LocalKnowledgeScope.fromJson(_mapOf(json['scope'])),
      permissions: LocalKnowledgePermissions.fromJson(
        _mapOf(json['permissions']),
      ),
      building: LocalBuildingInfo.fromJson(_mapOf(json['building'])),
      resident: LocalResidentInfo.fromJson(_mapOf(json['resident'])),
      knowledge: LocalKnowledgeSection.fromJson(_mapOf(json['knowledge'])),
      sync: LocalSyncInfo.fromJson(_mapOf(json['sync'])),
      metadata: _metadata(json, {
        'version',
        'generated_at',
        'scope',
        'permissions',
        'building',
        'resident',
        'knowledge',
        'sync',
      }),
    );
  }

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'version': version,
      'generated_at': generatedAt?.toIso8601String(),
      'scope': scope.toJson(),
      'permissions': permissions.toJson(),
      'building': building.toJson(),
      'resident': resident.toJson(),
      'knowledge': knowledge.toJson(),
      'sync': sync.toJson(),
    };

    if (metadata.isNotEmpty) {
      json['metadata'] = metadata;
    }

    return json;
  }
}

class LocalKnowledgeScope {
  const LocalKnowledgeScope({
    required this.buildingId,
    required this.userId,
    required this.role,
    required this.audience,
    this.metadata = const {},
  });

  final String buildingId;
  final String userId;
  final String role;
  final String audience;
  final Map<String, dynamic> metadata;

  factory LocalKnowledgeScope.fromJson(Map<String, dynamic> json) {
    return LocalKnowledgeScope(
      buildingId: json['building_id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      role: json['role']?.toString() ?? '',
      audience: json['audience']?.toString() ?? '',
      metadata: _metadata(json, {'building_id', 'user_id', 'role', 'audience'}),
    );
  }

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'building_id': buildingId,
      'user_id': userId,
      'role': role,
      'audience': audience,
    };

    if (metadata.isNotEmpty) {
      json['metadata'] = metadata;
    }

    return json;
  }
}

class LocalKnowledgePermissions {
  const LocalKnowledgePermissions({
    required this.canUseLocalAi,
    required this.canUseCloudAi,
    required this.canSyncDocuments,
    this.metadata = const {},
  });

  final bool canUseLocalAi;
  final bool canUseCloudAi;
  final bool canSyncDocuments;
  final Map<String, dynamic> metadata;

  factory LocalKnowledgePermissions.fromJson(Map<String, dynamic> json) {
    return LocalKnowledgePermissions(
      canUseLocalAi: json['can_use_local_ai'] as bool? ?? false,
      canUseCloudAi: json['can_use_cloud_ai'] as bool? ?? false,
      canSyncDocuments: json['can_sync_documents'] as bool? ?? false,
      metadata: _metadata(json, {
        'can_use_local_ai',
        'can_use_cloud_ai',
        'can_sync_documents',
      }),
    );
  }

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'can_use_local_ai': canUseLocalAi,
      'can_use_cloud_ai': canUseCloudAi,
      'can_sync_documents': canSyncDocuments,
    };

    if (metadata.isNotEmpty) {
      json['metadata'] = metadata;
    }

    return json;
  }
}

class LocalBuildingInfo {
  const LocalBuildingInfo({
    required this.id,
    required this.name,
    required this.timezone,
    required this.address,
    this.metadata = const {},
  });

  final String id;
  final String name;
  final String timezone;
  final String address;
  final Map<String, dynamic> metadata;

  factory LocalBuildingInfo.fromJson(Map<String, dynamic> json) {
    return LocalBuildingInfo(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      timezone: json['timezone']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      metadata: _metadata(json, {'id', 'name', 'timezone', 'address'}),
    );
  }

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'id': id,
      'name': name,
      'timezone': timezone,
      'address': address,
    };

    if (metadata.isNotEmpty) {
      json['metadata'] = metadata;
    }

    return json;
  }
}

class LocalResidentInfo {
  const LocalResidentInfo({
    required this.id,
    required this.units,
    required this.parkingStalls,
    required this.storageLockers,
    this.metadata = const {},
  });

  final String id;
  final List<LocalResidentUnit> units;
  final List<LocalResidentAsset> parkingStalls;
  final List<LocalResidentAsset> storageLockers;
  final Map<String, dynamic> metadata;

  factory LocalResidentInfo.fromJson(Map<String, dynamic> json) {
    return LocalResidentInfo(
      id: json['id']?.toString() ?? '',
      units: (json['units'] as List<dynamic>? ?? [])
          .map((item) => LocalResidentUnit.fromJson(_mapOf(item)))
          .toList(),
      parkingStalls: (json['parking_stalls'] as List<dynamic>? ?? [])
          .map((item) => LocalResidentAsset.fromJson(_mapOf(item)))
          .toList(),
      storageLockers: (json['storage_lockers'] as List<dynamic>? ?? [])
          .map((item) => LocalResidentAsset.fromJson(_mapOf(item)))
          .toList(),
      metadata: _metadata(json, {
        'id',
        'units',
        'parking_stalls',
        'storage_lockers',
      }),
    );
  }

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'id': id,
      'units': units.map((item) => item.toJson()).toList(),
      'parking_stalls': parkingStalls.map((item) => item.toJson()).toList(),
      'storage_lockers': storageLockers.map((item) => item.toJson()).toList(),
    };

    if (metadata.isNotEmpty) {
      json['metadata'] = metadata;
    }

    return json;
  }
}

class LocalResidentUnit {
  const LocalResidentUnit({
    required this.id,
    required this.unitNumber,
    required this.floor,
    required this.role,
    required this.isPrimary,
    required this.updatedAt,
    this.metadata = const {},
  });

  final String id;
  final String unitNumber;
  final String? floor;
  final String role;
  final bool isPrimary;
  final DateTime? updatedAt;
  final Map<String, dynamic> metadata;

  factory LocalResidentUnit.fromJson(Map<String, dynamic> json) {
    return LocalResidentUnit(
      id: json['id']?.toString() ?? '',
      unitNumber: json['unit_number']?.toString() ?? '',
      floor: json['floor']?.toString(),
      role: json['role']?.toString() ?? '',
      isPrimary: json['is_primary'] as bool? ?? false,
      updatedAt: _dateTime(json['updated_at']),
      metadata: _metadata(json, {
        'id',
        'unit_number',
        'floor',
        'role',
        'is_primary',
        'updated_at',
      }),
    );
  }

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'id': id,
      'unit_number': unitNumber,
      'floor': floor,
      'role': role,
      'is_primary': isPrimary,
      'updated_at': updatedAt?.toIso8601String(),
    };

    if (metadata.isNotEmpty) {
      json['metadata'] = metadata;
    }

    return json;
  }
}

class LocalResidentAsset {
  const LocalResidentAsset({
    required this.id,
    required this.unitId,
    required this.number,
    required this.label,
    required this.zone,
    required this.level,
    required this.updatedAt,
    this.metadata = const {},
  });

  final String id;
  final String unitId;
  final String number;
  final String? label;
  final String? zone;
  final String? level;
  final DateTime? updatedAt;
  final Map<String, dynamic> metadata;

  factory LocalResidentAsset.fromJson(Map<String, dynamic> json) {
    return LocalResidentAsset(
      id: json['id']?.toString() ?? '',
      unitId: json['unit_id']?.toString() ?? '',
      number:
          json['stall_number']?.toString() ??
          json['locker_number']?.toString() ??
          '',
      label: json['label']?.toString(),
      zone: json['zone']?.toString(),
      level: json['level']?.toString(),
      updatedAt: _dateTime(json['updated_at']),
      metadata: _metadata(json, {
        'id',
        'unit_id',
        'stall_number',
        'locker_number',
        'label',
        'zone',
        'level',
        'updated_at',
      }),
    );
  }

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'id': id,
      'unit_id': unitId,
      'stall_number': number,
      'label': label,
      'zone': zone,
      'level': level,
      'updated_at': updatedAt?.toIso8601String(),
    };

    if (metadata.isNotEmpty) {
      json['metadata'] = metadata;
    }

    return json;
  }
}

class LocalKnowledgeSection {
  const LocalKnowledgeSection({
    required this.announcements,
    required this.amenities,
    required this.rules,
    required this.documents,
    required this.documentChunks,
    required this.faq,
    required this.reservations,
    required this.maintenanceCategories,
    this.metadata = const {},
  });

  final List<LocalAnnouncementKnowledge> announcements;
  final List<LocalAmenityKnowledge> amenities;
  final List<Map<String, dynamic>> rules;
  final List<Map<String, dynamic>> documents;
  final List<LocalDocumentChunk> documentChunks;
  final List<Map<String, dynamic>> faq;
  final List<LocalReservationKnowledge> reservations;
  final List<LocalMaintenanceCategoryKnowledge> maintenanceCategories;
  final Map<String, dynamic> metadata;

  factory LocalKnowledgeSection.fromJson(Map<String, dynamic> json) {
    return LocalKnowledgeSection(
      announcements: (json['announcements'] as List<dynamic>? ?? [])
          .map((item) => LocalAnnouncementKnowledge.fromJson(_mapOf(item)))
          .toList(),
      amenities: (json['amenities'] as List<dynamic>? ?? [])
          .map((item) => LocalAmenityKnowledge.fromJson(_mapOf(item)))
          .toList(),
      rules: (json['rules'] as List<dynamic>? ?? [])
          .map((item) => _mapOf(item))
          .toList(),
      documents: (json['documents'] as List<dynamic>? ?? [])
          .map((item) => _mapOf(item))
          .toList(),
      documentChunks: (json['document_chunks'] as List<dynamic>? ?? [])
          .map((item) => LocalDocumentChunk.fromJson(_mapOf(item)))
          .toList(),
      faq: (json['faq'] as List<dynamic>? ?? [])
          .map((item) => _mapOf(item))
          .toList(),
      reservations: (json['reservations'] as List<dynamic>? ?? [])
          .map((item) => LocalReservationKnowledge.fromJson(_mapOf(item)))
          .toList(),
      maintenanceCategories:
          (json['maintenance_categories'] as List<dynamic>? ?? [])
              .map(
                (item) =>
                    LocalMaintenanceCategoryKnowledge.fromJson(_mapOf(item)),
              )
              .toList(),
      metadata: _metadata(json, {
        'announcements',
        'amenities',
        'rules',
        'documents',
        'document_chunks',
        'faq',
        'reservations',
        'maintenance_categories',
      }),
    );
  }

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'announcements': announcements.map((item) => item.toJson()).toList(),
      'amenities': amenities.map((item) => item.toJson()).toList(),
      'rules': rules.map((item) => _jsonOrNull(item)).toList(),
      'documents': documents.map((item) => _jsonOrNull(item)).toList(),
      'document_chunks': documentChunks.map((item) => item.toJson()).toList(),
      'faq': faq.map((item) => _jsonOrNull(item)).toList(),
      'reservations': reservations.map((item) => item.toJson()).toList(),
      'maintenance_categories': maintenanceCategories
          .map((item) => item.toJson())
          .toList(),
    };

    if (metadata.isNotEmpty) {
      json['metadata'] = metadata;
    }

    return json;
  }
}

class LocalDocumentChunk {
  const LocalDocumentChunk({
    required this.id,
    required this.documentId,
    required this.title,
    required this.chunkIndex,
    required this.content,
    required this.contentHash,
    required this.visibility,
    required this.audience,
    required this.updatedAt,
    this.embedding = const [],
    this.metadata = const {},
  });

  final String id;
  final String documentId;
  final String title;
  final int chunkIndex;
  final String content;
  final String contentHash;
  final String visibility;
  final String audience;
  final DateTime? updatedAt;
  final List<double> embedding;
  final Map<String, dynamic> metadata;

  factory LocalDocumentChunk.fromJson(Map<String, dynamic> json) {
    return LocalDocumentChunk(
      id: json['id']?.toString() ?? '',
      documentId: json['document_id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      chunkIndex: json['chunk_index'] as int? ?? 0,
      content: json['content']?.toString() ?? '',
      contentHash: json['content_hash']?.toString() ?? '',
      visibility: json['visibility']?.toString() ?? '',
      audience: json['audience']?.toString() ?? '',
      updatedAt: _dateTime(json['updated_at']),
      embedding: _doubleList(json['embedding']),
      metadata: _metadata(json, {
        'id',
        'document_id',
        'title',
        'chunk_index',
        'content',
        'content_hash',
        'visibility',
        'audience',
        'updated_at',
        'embedding',
      }),
    );
  }

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'id': id,
      'document_id': documentId,
      'title': title,
      'chunk_index': chunkIndex,
      'content': content,
      'content_hash': contentHash,
      'visibility': visibility,
      'audience': audience,
      'updated_at': updatedAt?.toIso8601String(),
    };
    if (embedding.isNotEmpty) {
      json['embedding'] = embedding;
    }
    if (metadata.isNotEmpty) {
      json['metadata'] = metadata;
    }
    return json;
  }
}

class LocalAmenityKnowledge {
  const LocalAmenityKnowledge({
    required this.id,
    required this.name,
    required this.type,
    required this.description,
    required this.isReservable,
    required this.reservationRules,
    required this.feeRules,
    required this.updatedAt,
    this.metadata = const {},
  });

  final String id;
  final String name;
  final String type;
  final String? description;
  final bool isReservable;
  final Map<String, dynamic> reservationRules;
  final Map<String, dynamic> feeRules;
  final DateTime? updatedAt;
  final Map<String, dynamic> metadata;

  factory LocalAmenityKnowledge.fromJson(Map<String, dynamic> json) {
    return LocalAmenityKnowledge(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      description: json['description']?.toString(),
      isReservable: json['is_reservable'] as bool? ?? false,
      reservationRules: _mapOf(json['reservation_rules']),
      feeRules: _mapOf(json['fee_rules']),
      updatedAt: _dateTime(json['updated_at']),
      metadata: _metadata(json, {
        'id',
        'name',
        'type',
        'description',
        'is_reservable',
        'reservation_rules',
        'fee_rules',
        'updated_at',
      }),
    );
  }

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'id': id,
      'name': name,
      'type': type,
      'description': description,
      'is_reservable': isReservable,
      'reservation_rules': reservationRules,
      'fee_rules': feeRules,
      'updated_at': updatedAt?.toIso8601String(),
    };
    if (metadata.isNotEmpty) {
      json['metadata'] = metadata;
    }
    return json;
  }
}

class LocalAnnouncementKnowledge {
  const LocalAnnouncementKnowledge({
    required this.id,
    required this.title,
    required this.body,
    required this.audience,
    required this.audiences,
    required this.allUnits,
    required this.pinned,
    required this.updatedAt,
    this.startsAt,
    this.expiresAt,
    this.metadata = const {},
  });

  final String id;
  final String title;
  final String body;
  final String audience;
  final List<String> audiences;
  final bool allUnits;
  final bool pinned;
  final DateTime? startsAt;
  final DateTime? expiresAt;
  final DateTime? updatedAt;
  final Map<String, dynamic> metadata;

  factory LocalAnnouncementKnowledge.fromJson(Map<String, dynamic> json) {
    return LocalAnnouncementKnowledge(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      audience: json['audience']?.toString() ?? '',
      audiences: _stringList(json['audiences']),
      allUnits: json['all_units'] as bool? ?? false,
      pinned: json['pinned'] as bool? ?? false,
      startsAt: _dateTime(json['starts_at']),
      expiresAt: _dateTime(json['expires_at']),
      updatedAt: _dateTime(json['updated_at']),
      metadata: _metadata(json, {
        'id',
        'title',
        'body',
        'audience',
        'audiences',
        'all_units',
        'pinned',
        'starts_at',
        'expires_at',
        'updated_at',
      }),
    );
  }

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'id': id,
      'title': title,
      'body': body,
      'audience': audience,
      'audiences': audiences,
      'all_units': allUnits,
      'pinned': pinned,
      'starts_at': startsAt?.toIso8601String(),
      'expires_at': expiresAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
    if (metadata.isNotEmpty) {
      json['metadata'] = metadata;
    }
    return json;
  }
}

class LocalReservationKnowledge {
  const LocalReservationKnowledge({
    required this.id,
    required this.amenityId,
    required this.status,
    required this.startsAt,
    required this.endsAt,
    required this.unitId,
    required this.updatedAt,
    this.amenityName,
    this.metadata = const {},
  });

  final String id;
  final String amenityId;
  final String? amenityName;
  final String status;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final String? unitId;
  final DateTime? updatedAt;
  final Map<String, dynamic> metadata;

  factory LocalReservationKnowledge.fromJson(Map<String, dynamic> json) {
    return LocalReservationKnowledge(
      id: json['id']?.toString() ?? '',
      amenityId: json['amenity_id']?.toString() ?? '',
      amenityName: json['amenity_name']?.toString(),
      status: json['status']?.toString() ?? '',
      startsAt: _dateTime(json['starts_at']),
      endsAt: _dateTime(json['ends_at']),
      unitId: json['unit_id']?.toString(),
      updatedAt: _dateTime(json['updated_at']),
      metadata: _metadata(json, {
        'id',
        'amenity_id',
        'amenity_name',
        'status',
        'starts_at',
        'ends_at',
        'unit_id',
        'updated_at',
      }),
    );
  }

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'id': id,
      'amenity_id': amenityId,
      'amenity_name': amenityName,
      'status': status,
      'starts_at': startsAt?.toIso8601String(),
      'ends_at': endsAt?.toIso8601String(),
      'unit_id': unitId,
      'updated_at': updatedAt?.toIso8601String(),
    };
    if (metadata.isNotEmpty) {
      json['metadata'] = metadata;
    }
    return json;
  }
}

class LocalMaintenanceCategoryKnowledge {
  const LocalMaintenanceCategoryKnowledge({
    required this.id,
    required this.label,
    this.metadata = const {},
  });

  final String id;
  final String label;
  final Map<String, dynamic> metadata;

  factory LocalMaintenanceCategoryKnowledge.fromJson(
    Map<String, dynamic> json,
  ) {
    return LocalMaintenanceCategoryKnowledge(
      id: json['id']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      metadata: _metadata(json, {'id', 'label'}),
    );
  }

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{'id': id, 'label': label};
    if (metadata.isNotEmpty) {
      json['metadata'] = metadata;
    }
    return json;
  }
}

class LocalSyncInfo {
  const LocalSyncInfo({
    required this.since,
    required this.nextCursor,
    required this.hasMore,
    this.metadata = const {},
  });

  final DateTime? since;
  final String? nextCursor;
  final bool hasMore;
  final Map<String, dynamic> metadata;

  factory LocalSyncInfo.fromJson(Map<String, dynamic> json) {
    return LocalSyncInfo(
      since: _dateTime(json['since']),
      nextCursor: json['next_cursor']?.toString(),
      hasMore: json['has_more'] as bool? ?? false,
      metadata: _metadata(json, {'since', 'next_cursor', 'has_more'}),
    );
  }

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'since': since?.toIso8601String(),
      'next_cursor': nextCursor,
      'has_more': hasMore,
    };
    if (metadata.isNotEmpty) {
      json['metadata'] = metadata;
    }
    return json;
  }
}

String localKnowledgePackToJsonString(LocalKnowledgePack pack) {
  return jsonEncode(pack.toJson());
}

LocalKnowledgePack localKnowledgePackFromJsonString(String value) {
  return LocalKnowledgePack.fromJson(jsonDecode(value) as Map<String, dynamic>);
}
