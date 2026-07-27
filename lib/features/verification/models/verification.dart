import 'verification_document.dart';

class VerificationModel {
  final String id;
  final String status;
  final String verificationType;
  final String? buildingId;
  final String? unitId;
  final DateTime? submittedAt;
  final List<VerificationDocumentModel> documents;
  final String? rejectionReason;

  VerificationModel({
    required this.id,
    required this.status,
    required this.verificationType,
    this.buildingId,
    this.unitId,
    this.submittedAt,
    this.documents = const [],
    this.rejectionReason,
  });

  factory VerificationModel.fromJson(Map<String, dynamic> json) {
    final docs =
        (json['documents'] as List<dynamic>?)
            ?.map(
              (d) =>
                  VerificationDocumentModel.fromJson(d as Map<String, dynamic>),
            )
            .toList() ??
        [];

    return VerificationModel(
      id: json['id'] as String,
      status: json['status'] as String? ?? 'pending',
      buildingId: json['building_id'] as String?,
      unitId: json['unit_id'] as String?,
      verificationType: json['verification_type'] as String? ?? 'resident',
      submittedAt: json['submitted_at'] != null
          ? DateTime.tryParse(json['submitted_at'] as String)
          : null,
      documents: docs,
      rejectionReason: json['rejection_reason'] as String?,
    );
  }
}
