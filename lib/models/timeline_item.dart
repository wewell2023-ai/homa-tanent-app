class TimelineActor {
  const TimelineActor({required this.id, required this.name});

  final String id;
  final String name;

  factory TimelineActor.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const TimelineActor(id: '', name: '');
    }
    return TimelineActor(
      id: json['id']?.toString() ?? '',
      name: json['name'] as String? ?? '',
    );
  }
}

class TimelineItem {
  const TimelineItem({
    required this.id,
    required this.eventType,
    required this.action,
    required this.message,
    required this.severity,
    required this.createdAt,
    this.actor,
    this.target,
    this.entityLabel,
  });

  final String id;
  final String eventType;
  final String action;
  final String message;
  final String severity;
  final String createdAt;
  final TimelineActor? actor;
  final TimelineActor? target;
  final String? entityLabel;

  factory TimelineItem.fromJson(Map<String, dynamic> json) {
    final entity = json['entity'] as Map<String, dynamic>?;
    return TimelineItem(
      id: json['id'] as String,
      eventType: json['event_type'] as String,
      action: json['action'] as String? ?? json['event_type'] as String,
      message: json['message'] as String? ?? json['title'] as String? ?? '',
      severity: json['severity'] as String? ?? 'neutral',
      createdAt: json['created_at'] as String,
      actor: json['actor'] != null
          ? TimelineActor.fromJson(json['actor'] as Map<String, dynamic>)
          : null,
      target: json['target'] != null
          ? TimelineActor.fromJson(json['target'] as Map<String, dynamic>)
          : null,
      entityLabel: entity?['label'] as String?,
    );
  }
}
