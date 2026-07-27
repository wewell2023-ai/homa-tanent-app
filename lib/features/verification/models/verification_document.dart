enum UploadStatus { local, uploading, uploaded, failed }

class VerificationDocumentModel {
  final String? id; // server id after upload
  final String localPath; // device file path only — never an HTTP URL
  final String? remoteUrl; // server download URL after upload
  final String category; // e.g. 'government_id', 'ownership'
  final String fileName;
  final bool needsReplacement;
  final String? rejectionReason;
  final UploadStatus uploadStatus;

  VerificationDocumentModel({
    this.id,
    this.localPath = '',
    this.remoteUrl,
    required this.category,
    required this.fileName,
    this.needsReplacement = false,
    this.rejectionReason,
    this.uploadStatus = UploadStatus.local,
  });

  static bool isHttpUrl(String? value) {
    if (value == null || value.isEmpty) return false;
    final uri = Uri.tryParse(value);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  bool get hasLocalFile => localPath.isNotEmpty && !isHttpUrl(localPath);

  bool get hasRemotePreview => remoteUrl != null && isHttpUrl(remoteUrl);

  bool get isReadyForSubmit =>
      (uploadStatus == UploadStatus.uploaded && id != null) || hasLocalFile;

  VerificationDocumentModel copyWith({
    String? id,
    String? localPath,
    String? remoteUrl,
    String? category,
    String? fileName,
    bool? needsReplacement,
    String? rejectionReason,
    UploadStatus? uploadStatus,
  }) {
    return VerificationDocumentModel(
      id: id ?? this.id,
      localPath: localPath ?? this.localPath,
      remoteUrl: remoteUrl ?? this.remoteUrl,
      category: category ?? this.category,
      fileName: fileName ?? this.fileName,
      needsReplacement: needsReplacement ?? this.needsReplacement,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      uploadStatus: uploadStatus ?? this.uploadStatus,
    );
  }

  factory VerificationDocumentModel.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String?;
    final metadata = json['metadata'] as Map<String, dynamic>?;
    final needsReplacement =
        metadata != null &&
        (metadata['needs_replacement'] == true ||
            metadata['needs_replacement'] == 'true');
    final rejectionReason = metadata != null
        ? (metadata['reason'] as String? ??
              metadata['rejection_reason'] as String?)
        : null;
    final downloadUrl = json['download_url'] as String?;
    final rawLocalPath = json['local_path'] as String? ?? '';
    final localPath = isHttpUrl(rawLocalPath) ? '' : rawLocalPath;

    return VerificationDocumentModel(
      id: id,
      localPath: localPath,
      remoteUrl: isHttpUrl(downloadUrl) ? downloadUrl : null,
      category: json['category'] as String? ?? 'other',
      fileName: json['original_name'] as String? ?? 'Document',
      needsReplacement: needsReplacement,
      rejectionReason: rejectionReason,
      uploadStatus: id != null ? UploadStatus.uploaded : UploadStatus.local,
    );
  }
}
