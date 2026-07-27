class OperationalVerification {
  const OperationalVerification({
    required this.id,
    required this.verificationType,
    required this.verificationTypeLabel,
    required this.status,
    this.expiresAt,
    this.isExpiringSoon = false,
    this.submittedAt,
    this.submitterNotes,
    this.rejectionReason,
    this.reviewerNotes,
    this.document,
    this.documents = const [],
    this.unitNumber,
  });

  final String id;
  final String verificationType;
  final String verificationTypeLabel;
  final String status;
  final DateTime? expiresAt;
  final bool isExpiringSoon;
  final DateTime? submittedAt;
  final String? submitterNotes;
  final String? rejectionReason;
  final String? reviewerNotes;
  final VerificationDocument? document;
  final List<VerificationDocument> documents;
  final String? unitNumber;

  bool get needsAction =>
      status == 'resubmit_required' || status == 'rejected' || status == 'expired';

  factory OperationalVerification.fromJson(Map<String, dynamic> json) {
    final unit = json['unit'] as Map<String, dynamic>?;
    final doc = json['document'];
    final docs = json['documents'];
    return OperationalVerification(
      id: json['id'] as String,
      verificationType: json['verification_type'] as String? ?? 'other',
      verificationTypeLabel:
          json['verification_type_label'] as String? ?? 'Verification',
      status: json['status'] as String? ?? 'pending',
      expiresAt: _parseDate(json['expires_at']),
      isExpiringSoon: json['is_expiring_soon'] as bool? ?? false,
      submittedAt: _parseDate(json['submitted_at']),
      submitterNotes: json['submitter_notes'] as String?,
      rejectionReason: json['rejection_reason'] as String?,
      reviewerNotes: json['reviewer_notes'] as String?,
      unitNumber: unit?['unit_number'] as String?,
      document: doc is Map<String, dynamic>
          ? VerificationDocument.fromJson(doc)
          : null,
      documents: docs is List
          ? docs
              .whereType<Map<String, dynamic>>()
              .map(VerificationDocument.fromJson)
              .toList()
          : const [],
    );
  }
}

class VerificationDocument {
  const VerificationDocument({
    required this.id,
    required this.originalName,
    required this.downloadUrl,
    this.mimeType,
  });

  final String id;
  final String originalName;
  final String downloadUrl;
  final String? mimeType;

  factory VerificationDocument.fromJson(Map<String, dynamic> json) {
    return VerificationDocument(
      id: json['id'] as String,
      originalName: json['original_name'] as String? ?? 'Document',
      downloadUrl: json['download_url'] as String? ?? '',
      mimeType: json['mime_type'] as String?,
    );
  }
}

DateTime? _parseDate(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value as String);
}

const verificationTypeOptions = <Map<String, String>>[
  {'value': 'ownership', 'label': 'Ownership proof'},
  {'value': 'tenant_lease', 'label': 'Tenant lease'},
  {'value': 'vehicle_registration', 'label': 'Vehicle registration'},
  {'value': 'insurance', 'label': 'Insurance proof'},
  {'value': 'occupancy', 'label': 'Occupancy validation'},
  {'value': 'other', 'label': 'Other'},
];

String categoryForVerificationType(String type) {
  return switch (type) {
    'tenant_lease' || 'ownership' || 'occupancy' => 'identity',
    'insurance' => 'billing',
    'vehicle_registration' => 'building',
    _ => 'other',
  };
}
