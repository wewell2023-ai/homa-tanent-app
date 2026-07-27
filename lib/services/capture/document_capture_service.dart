abstract class DocumentCaptureService {
  /// Present camera UI and capture an image, returns a local file path (or base64) or null if cancelled.
  Future<String?> captureImage({required String purpose});

  /// Pick an existing image from device storage, returns local path or null.
  Future<String?> pickImageFromDevice({required String purpose});

  /// Analyze an image (OCR + face-match) and return a result map.
  Future<DocAnalysisResult> analyzeImage(String imagePath);
}

class DocAnalysisResult {
  final Map<String, String> fields; // extracted fields like name, dob, id
  final double ocrConfidence; // 0-1
  final double faceMatchConfidence; // 0-1
  final List<String> flags; // e.g. ['blurry','mismatch']

  DocAnalysisResult({
    required this.fields,
    this.ocrConfidence = 0.0,
    this.faceMatchConfidence = 0.0,
    this.flags = const [],
  });
}
