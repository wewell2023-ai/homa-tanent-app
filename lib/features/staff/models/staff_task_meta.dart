class StaffTaskAttachment {
  const StaffTaskAttachment({
    required this.id,
    required this.label,
    this.downloadUrl,
  });

  final String id;
  final String label;
  final String? downloadUrl;

  static StaffTaskAttachment fromJson(Map<String, dynamic> json) {
    return StaffTaskAttachment(
      id: '${json['id']}',
      label: json['file_name'] as String? ?? json['name'] as String? ?? 'Attachment',
      downloadUrl: json['download_url'] as String? ?? json['file_url'] as String?,
    );
  }
}

class StaffTaskHistoryEntry {
  const StaffTaskHistoryEntry({
    required this.action,
    this.oldValue,
    this.newValue,
    this.performerName,
    this.createdAt,
  });

  final String action;
  final String? oldValue;
  final String? newValue;
  final String? performerName;
  final String? createdAt;

  static StaffTaskHistoryEntry fromJson(Map<String, dynamic> json) {
    final performer = json['performer'] as Map<String, dynamic>?;
    return StaffTaskHistoryEntry(
      action: json['action'] as String? ?? 'updated',
      oldValue: json['old_value']?.toString(),
      newValue: json['new_value']?.toString(),
      performerName: performer?['name'] as String?,
      createdAt: json['created_at'] as String?,
    );
  }
}

List<StaffTaskAttachment> parseAttachments(dynamic raw) {
  if (raw is! List) return const [];
  return raw
      .map((e) => StaffTaskAttachment.fromJson(e as Map<String, dynamic>))
      .toList();
}

List<StaffTaskHistoryEntry> parseHistory(dynamic raw) {
  if (raw is! List) return const [];
  return raw
      .map((e) => StaffTaskHistoryEntry.fromJson(e as Map<String, dynamic>))
      .toList();
}
