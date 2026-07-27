class UploadedDocument {
  const UploadedDocument({
    required this.id,
    required this.originalName,
    required this.mimeType,
    this.path,
    this.url,
    this.downloadUrl,
    this.sizeBytes,
  });

  final String id;
  final String originalName;
  final String mimeType;
  final String? path;
  final String? url;
  final String? downloadUrl;
  final int? sizeBytes;

  /// The backend may expose an image URL as `url` or a signed document URL as
  /// `download_url`. Never derive either URL from a storage path.
  String? get renderUrl => url ?? downloadUrl;

  factory UploadedDocument.fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString();
    if (id == null || id.isEmpty) {
      throw const FormatException('Upload response did not contain an id');
    }

    return UploadedDocument(
      id: id,
      originalName: json['original_name']?.toString() ?? 'Upload',
      mimeType: json['mime_type']?.toString() ?? 'application/octet-stream',
      path: json['path']?.toString(),
      url: json['url']?.toString(),
      downloadUrl: json['download_url']?.toString(),
      sizeBytes: (json['size_bytes'] as num?)?.toInt(),
    );
  }
}
