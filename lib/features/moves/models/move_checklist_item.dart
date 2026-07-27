class MoveChecklistItem {
  const MoveChecklistItem({
    required this.id,
    required this.label,
    required this.status,
    required this.required,
  });

  final String id;
  final String label;
  final String status;
  final bool required;

  bool get isDone => status == 'done';
  bool get isBlocked => status == 'blocked';
  bool get isPending => !isDone && !isBlocked;

  factory MoveChecklistItem.fromJson(Map<String, dynamic> json) {
    return MoveChecklistItem(
      id: json['id']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      status: json['status']?.toString() ?? 'pending',
      required: json['required'] == true,
    );
  }
}

class MoveBlockerItem {
  const MoveBlockerItem({
    required this.id,
    required this.label,
    required this.severity,
    this.detail,
  });

  final String id;
  final String label;
  final String severity;
  final String? detail;

  bool get isBlocking => severity == 'blocking';

  factory MoveBlockerItem.fromJson(Map<String, dynamic> json) {
    return MoveBlockerItem(
      id: json['id']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      severity: json['severity']?.toString() ?? 'warning',
      detail: json['detail']?.toString(),
    );
  }
}
