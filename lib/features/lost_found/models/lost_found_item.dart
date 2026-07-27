class LostFoundPhoto {
  const LostFoundPhoto({
    required this.id,
    this.downloadUrl,
    this.originalName,
  });

  final String id;
  final String? downloadUrl;
  final String? originalName;

  factory LostFoundPhoto.fromJson(Map<String, dynamic> json) {
    return LostFoundPhoto(
      id: json['id'] as String,
      downloadUrl: json['download_url'] as String?,
      originalName: json['original_name'] as String?,
    );
  }
}

class LostFoundMatch {
  const LostFoundMatch({
    required this.id,
    required this.confidenceScore,
    required this.status,
    this.counterpart,
  });

  final String id;
  final double confidenceScore;
  final String status;
  final LostFoundItem? counterpart;

  factory LostFoundMatch.fromJson(Map<String, dynamic> json) {
    final lost = json['lost_item'];
    final found = json['found_item'];

    return LostFoundMatch(
      id: json['id'] as String,
      confidenceScore: (json['confidence_score'] as num?)?.toDouble() ?? 0,
      status: json['status'] as String? ?? 'pending',
      counterpart: lost is Map<String, dynamic>
          ? LostFoundItem.fromJson(lost)
          : found is Map<String, dynamic>
              ? LostFoundItem.fromJson(found)
              : null,
    );
  }
}

class LostFoundTimelineEvent {
  const LostFoundTimelineEvent({
    required this.key,
    required this.label,
    this.occurredAt,
    this.actorName,
  });

  final String key;
  final String label;
  final String? occurredAt;
  final String? actorName;

  factory LostFoundTimelineEvent.fromJson(Map<String, dynamic> json) {
    return LostFoundTimelineEvent(
      key: json['key'] as String? ?? '',
      label: json['label'] as String? ?? '',
      occurredAt: json['occurred_at'] as String?,
      actorName: json['actor_name'] as String?,
    );
  }
}

class LostFoundItem {
  const LostFoundItem({
    required this.id,
    required this.itemState,
    required this.itemType,
    required this.title,
    required this.description,
    required this.location,
    required this.status,
    required this.reportedAt,
    this.color,
    this.photoDocumentId,
    this.photos = const [],
    this.possibleMatches = const [],
  });

  final String id;
  final String itemState;
  final String itemType;
  final String title;
  final String description;
  final String location;
  final String status;
  final String reportedAt;
  final String? color;
  final String? photoDocumentId;
  final List<LostFoundPhoto> photos;
  final List<LostFoundMatch> possibleMatches;

  factory LostFoundItem.fromJson(Map<String, dynamic> json) {
    final photosJson = json['photos'];
    final matchesJson = json['possible_matches'];

    return LostFoundItem(
      id: json['id'] as String,
      itemState: json['item_state'] as String,
      itemType: json['item_type'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      location: json['location'] as String,
      status: json['status'] as String,
      reportedAt: json['reported_at'] as String? ?? '',
      color: json['color'] as String?,
      photoDocumentId: json['photo_document_id'] as String?,
      photos: photosJson is List
          ? photosJson
              .map((e) => LostFoundPhoto.fromJson(e as Map<String, dynamic>))
              .toList()
          : const [],
      possibleMatches: matchesJson is List
          ? matchesJson
              .map((e) => LostFoundMatch.fromJson(e as Map<String, dynamic>))
              .toList()
          : const [],
    );
  }
}
