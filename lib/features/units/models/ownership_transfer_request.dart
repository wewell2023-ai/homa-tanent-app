class OwnershipTransferRequest {
  const OwnershipTransferRequest({
    required this.id,
    required this.unitId,
    required this.currentOwnerUserId,
    required this.requestedNewOwnerUserId,
    required this.effectiveDate,
    required this.status,
    this.documentIds = const [],
    this.createdBy,
    this.approvedBy,
    this.rejectedBy,
    this.cancelledBy,
    this.approvedAt,
    this.rejectedAt,
    this.cancelledAt,
    this.rejectionReason,
    this.requestedOwnerEmail,
    this.requestedOwnerName,
    this.notes,
    this.submittedAt,
  });

  final String id;
  final String unitId;
  final String currentOwnerUserId;
  final String requestedNewOwnerUserId;
  final DateTime effectiveDate;
  final String status;
  final List<String> documentIds;
  final String? createdBy;
  final String? approvedBy;
  final String? rejectedBy;
  final String? cancelledBy;
  final DateTime? approvedAt;
  final DateTime? rejectedAt;
  final DateTime? cancelledAt;
  final String? rejectionReason;
  final String? requestedOwnerEmail;
  final String? requestedOwnerName;
  final String? notes;
  final DateTime? submittedAt;

  bool get isPending => status.toLowerCase() == 'pending_manager_approval';

  String get statusLabel {
    return switch (status.toLowerCase()) {
      'pending_manager_approval' => 'Pending Manager Approval',
      'approved' => 'Approved',
      'rejected' => 'Rejected',
      'cancelled' => 'Cancelled',
      _ => status.replaceAll('_', ' '),
    };
  }

  String get requestedOwnerLabel {
    final name = requestedOwnerName?.trim();
    if (name != null && name.isNotEmpty) return name;

    final email = requestedOwnerEmail?.trim();
    if (email != null && email.isNotEmpty) return email;

    return 'User #$requestedNewOwnerUserId';
  }

  String get effectiveDateLabel => _formatDate(effectiveDate);

  String get submittedDateLabel {
    final submitted = submittedAt;
    if (submitted == null) return 'Pending';
    return _formatDateTime(submitted);
  }

  OwnershipTransferRequest copyWith({
    String? id,
    String? unitId,
    String? currentOwnerUserId,
    String? requestedNewOwnerUserId,
    DateTime? effectiveDate,
    String? status,
    List<String>? documentIds,
    String? createdBy,
    String? approvedBy,
    String? rejectedBy,
    String? cancelledBy,
    DateTime? approvedAt,
    DateTime? rejectedAt,
    DateTime? cancelledAt,
    String? rejectionReason,
    String? requestedOwnerEmail,
    String? requestedOwnerName,
    String? notes,
    DateTime? submittedAt,
  }) {
    return OwnershipTransferRequest(
      id: id ?? this.id,
      unitId: unitId ?? this.unitId,
      currentOwnerUserId: currentOwnerUserId ?? this.currentOwnerUserId,
      requestedNewOwnerUserId:
          requestedNewOwnerUserId ?? this.requestedNewOwnerUserId,
      effectiveDate: effectiveDate ?? this.effectiveDate,
      status: status ?? this.status,
      documentIds: documentIds ?? this.documentIds,
      createdBy: createdBy ?? this.createdBy,
      approvedBy: approvedBy ?? this.approvedBy,
      rejectedBy: rejectedBy ?? this.rejectedBy,
      cancelledBy: cancelledBy ?? this.cancelledBy,
      approvedAt: approvedAt ?? this.approvedAt,
      rejectedAt: rejectedAt ?? this.rejectedAt,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      requestedOwnerEmail: requestedOwnerEmail ?? this.requestedOwnerEmail,
      requestedOwnerName: requestedOwnerName ?? this.requestedOwnerName,
      notes: notes ?? this.notes,
      submittedAt: submittedAt ?? this.submittedAt,
    );
  }

  factory OwnershipTransferRequest.fromJson(Map<String, dynamic> json) {
    return OwnershipTransferRequest(
      id: json['id']?.toString() ?? '',
      unitId: json['unit_id']?.toString() ?? '',
      currentOwnerUserId: json['current_owner_user_id']?.toString() ?? '',
      requestedNewOwnerUserId:
          json['requested_new_owner_user_id']?.toString() ?? '',
      effectiveDate: _parseDate(json['effective_date']) ?? DateTime.now(),
      status: json['status']?.toString() ?? 'pending_manager_approval',
      documentIds: _parseStringList(json['document_ids']),
      createdBy: json['created_by']?.toString(),
      approvedBy: json['approved_by']?.toString(),
      rejectedBy: json['rejected_by']?.toString(),
      cancelledBy: json['cancelled_by']?.toString(),
      approvedAt: _parseDateTime(json['approved_at']),
      rejectedAt: _parseDateTime(json['rejected_at']),
      cancelledAt: _parseDateTime(json['cancelled_at']),
      rejectionReason: json['rejection_reason']?.toString(),
      requestedOwnerEmail:
          json['requested_owner_email']?.toString() ??
          json['recipient_email']?.toString() ??
          json['new_owner_email']?.toString(),
      requestedOwnerName:
          json['requested_owner_name']?.toString() ??
          json['requested_new_owner_name']?.toString() ??
          json['new_owner_name']?.toString(),
      notes: json['notes']?.toString(),
      submittedAt:
          _parseDateTime(json['created_at']) ??
          _parseDateTime(json['submitted_at']) ??
          _parseDateTime(json['requested_at']),
    );
  }
}

List<String> _parseStringList(dynamic raw) {
  if (raw is! Iterable) return const [];
  return raw
      .map((item) => item?.toString())
      .whereType<String>()
      .map((item) => item.trim())
      .where((item) => item.isNotEmpty)
      .toList(growable: false);
}

DateTime? _parseDate(dynamic raw) {
  if (raw == null) return null;
  if (raw is DateTime) return raw;
  final parsed = DateTime.tryParse(raw.toString());
  if (parsed == null) return null;
  return DateTime(parsed.year, parsed.month, parsed.day);
}

DateTime? _parseDateTime(dynamic raw) {
  if (raw == null) return null;
  if (raw is DateTime) return raw;
  return DateTime.tryParse(raw.toString());
}

String _formatDate(DateTime value) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[value.month - 1]} ${value.day}, ${value.year}';
}

String _formatDateTime(DateTime value) {
  final date = _formatDate(value);
  final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
  final minute = value.minute.toString().padLeft(2, '0');
  final period = value.hour >= 12 ? 'PM' : 'AM';
  return '$date • $hour:$minute $period';
}
