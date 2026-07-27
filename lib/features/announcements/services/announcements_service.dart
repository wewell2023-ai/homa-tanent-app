import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/dio_provider.dart';

final announcementsServiceProvider = Provider<AnnouncementsService>((ref) {
  return AnnouncementsService(ref.watch(dioProvider));
});

class AnnouncementAttachment {
  const AnnouncementAttachment({required this.fileUrl, this.fileType});

  final String fileUrl;
  final String? fileType;

  factory AnnouncementAttachment.fromJson(Map<String, dynamic> json) {
    return AnnouncementAttachment(
      fileUrl: json['file_url'] as String? ?? '',
      fileType: json['file_type'] as String?,
    );
  }
}

class BuildingAnnouncement {
  const BuildingAnnouncement({
    required this.id,
    required this.buildingId,
    required this.type,
    required this.priority,
    required this.audience,
    required this.audiences,
    required this.allUnits,
    required this.unitIds,
    required this.title,
    required this.body,
    this.startsAt,
    this.expiresAt,
    this.pinned = false,
    this.preview,
    this.createdAt,
    this.buildingName,
    this.creatorName,
    this.attachments = const [],
  });

  final String id;
  final String buildingId;
  final String type;
  final String priority;
  final String audience;
  final List<String> audiences;
  final bool allUnits;
  final List<String> unitIds;
  final String title;
  final String body;
  final String? startsAt;
  final String? expiresAt;
  final bool pinned;
  final String? preview;
  final String? createdAt;
  final String? buildingName;
  final String? creatorName;
  final List<AnnouncementAttachment> attachments;

  factory BuildingAnnouncement.fromJson(Map<String, dynamic> json) {
    final building = json['building'] as Map<String, dynamic>?;
    final creator = json['creator'] as Map<String, dynamic>?;
    final audienceList = (json['audiences'] as List<dynamic>? ?? [])
        .map((item) => item.toString())
        .toList();
    final unitIds = _extractUnitIds(json);
    final attachmentList = (json['attachments'] as List<dynamic>? ?? [])
        .map((item) => AnnouncementAttachment.fromJson(item as Map<String, dynamic>))
        .toList();
    return BuildingAnnouncement(
      id: json['id']?.toString() ?? '',
      buildingId: json['building_id']?.toString() ?? '',
      type: _normalizeType(json['type']),
      priority: json['priority'] as String? ?? 'normal',
      audience: json['audience'] as String? ?? 'tenants',
      audiences: audienceList.isNotEmpty
          ? audienceList
          : [json['audience'] as String? ?? 'tenants'],
      allUnits: json['all_units'] as bool? ?? false,
      unitIds: unitIds,
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      startsAt: json['starts_at'] as String?,
      expiresAt: json['expires_at'] as String?,
      pinned: json['pinned'] as bool? ?? false,
      preview: json['preview'] as String?,
      createdAt: json['created_at'] as String?,
      buildingName: building?['name'] as String?,
      creatorName: creator?['name'] as String?,
      attachments: attachmentList,
    );
  }

  bool get isHighPriority =>
      priority == 'urgent' || priority == 'emergency' || priority == 'important';

  bool get isScheduled {
    if (startsAt == null || startsAt!.isEmpty) return false;
    final parsed = DateTime.tryParse(startsAt!);
    return parsed != null && parsed.isAfter(DateTime.now());
  }
}

List<String> _extractUnitIds(Map<String, dynamic> json) {
  final sources = <Object?>[
    json['unit_ids'],
    json['units'],
    json['assigned_units'],
    json['unit_assignments'],
    json['announcement_units'],
  ];

  final unitIds = <String>[];
  for (final source in sources) {
    unitIds.addAll(_unitIdsFromSource(source));
  }
  return unitIds
      .map((id) => id.trim())
      .where((id) => id.isNotEmpty)
      .toSet()
      .toList();
}

List<String> _unitIdsFromSource(Object? source) {
  if (source is List) {
    return source.expand(_unitIdsFromSource).toList();
  }

  if (source is Map<String, dynamic>) {
    final nestedList = source['data'];
    if (nestedList is List) {
      return nestedList.expand(_unitIdsFromSource).toList();
    }

    final directId = _unitIdFromMap(source);
    if (directId != null) {
      return [directId];
    }

    final nestedUnit = source['unit'];
    if (nestedUnit is Map<String, dynamic>) {
      final nestedId = _unitIdFromMap(nestedUnit);
      if (nestedId != null) {
        return [nestedId];
      }
    }

    return const [];
  }

  if (source is String) {
    return [source];
  }

  return const [];
}

String? _unitIdFromMap(Map<String, dynamic> json) {
  final candidates = <Object?>[
    json['unit_id'],
    json['id'],
    json['unitId'],
    json['uuid'],
  ];

  for (final candidate in candidates) {
    final value = candidate?.toString().trim();
    if (value != null && value.isNotEmpty) {
      return value;
    }
  }

  return null;
}

String _normalizeType(Object? raw) {
  final value = raw?.toString().trim().toLowerCase() ?? 'notice';
  switch (value) {
    case 'notice':
    case 'maintenance':
    case 'event':
    case 'package':
    case 'security':
    case 'emergency':
      return value;
    default:
      return 'notice';
  }
}

class AnnouncementsService {
  AnnouncementsService(this._dio);

  final Dio _dio;

  Future<List<BuildingAnnouncement>> list({
    Map<String, dynamic>? queryParameters,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/announcements',
      queryParameters: queryParameters,
    );
    final data = response.data?['data'];
    if (data is List) {
      return data
          .cast<Map<String, dynamic>>()
          .map(BuildingAnnouncement.fromJson)
          .toList();
    }
    return const [];
  }

  Future<BuildingAnnouncement> getById(String id) async {
    final response = await _dio.get<Map<String, dynamic>>('/announcements/$id');
    final data = response.data?['data'];
    if (data is Map<String, dynamic>) {
      return BuildingAnnouncement.fromJson(data);
    }
    throw const FormatException('Invalid announcement response');
  }
}
