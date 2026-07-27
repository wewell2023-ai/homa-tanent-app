class ServiceMessage {
  const ServiceMessage({
    required this.id,
    required this.body,
    this.senderName,
    this.createdAt,
    this.systemGenerated = false,
  });

  final String id;
  final String body;
  final String? senderName;
  final String? createdAt;
  final bool systemGenerated;

  factory ServiceMessage.fromJson(Map<String, dynamic> json) {
    final sender = json['sender'] as Map<String, dynamic>?;
    return ServiceMessage(
      id: json['id'] as String,
      body: json['body'] as String? ?? '',
      senderName: sender?['name'] as String?,
      createdAt: json['created_at'] as String?,
      systemGenerated: json['system_generated'] as bool? ?? false,
    );
  }
}

class ServiceConversation {
  const ServiceConversation({
    required this.id,
    required this.type,
    required this.status,
    required this.subject,
    this.priority = 'normal',
    this.assignedRole,
    this.unitNumber,
    this.lastMessageAt,
    this.assignedToUserId,
    this.messages = const [],
  });

  final String id;
  final String type;
  final String status;
  final String subject;
  final String priority;
  final String? assignedRole;
  final String? unitNumber;
  final String? lastMessageAt;
  final String? assignedToUserId;
  final List<ServiceMessage> messages;

  factory ServiceConversation.fromJson(Map<String, dynamic> json) {
    final unit = json['unit'] as Map<String, dynamic>?;
    final messages = json['messages'] as List<dynamic>?;
    return ServiceConversation(
      id: json['id'] as String,
      type: json['type'] as String? ?? 'general',
      status: json['status'] as String? ?? 'open',
      subject: json['subject'] as String? ?? '',
      priority: json['priority'] as String? ?? 'normal',
      assignedRole: json['assigned_role'] as String?,
      unitNumber: unit?['unit_number'] as String?,
      lastMessageAt: json['last_message_at'] as String?,
      assignedToUserId: json['assigned_to_user_id']?.toString(),
      messages: messages
              ?.map((e) => ServiceMessage.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }

  String get statusLabel {
    return switch (status) {
      'waiting_for_resident' => 'Waiting for you',
      'waiting_for_staff' => 'Waiting for staff',
      'resolved' => 'Resolved',
      'closed' => 'Closed',
      _ => 'Open',
    };
  }
}
