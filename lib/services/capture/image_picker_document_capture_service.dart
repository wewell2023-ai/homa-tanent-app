import 'package:image_picker/image_picker.dart';

import 'document_capture_service.dart';

/// Picks or captures real device files via image_picker.
class ImagePickerDocumentCaptureService implements DocumentCaptureService {
  ImagePickerDocumentCaptureService({ImagePicker? picker})
      : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<String?> captureImage({required String purpose}) async {
    final file = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
    );
    return file?.path;
  }

  @override
  Future<String?> pickImageFromDevice({required String purpose}) async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    return file?.path;
  }

  @override
  Future<DocAnalysisResult> analyzeImage(String imagePath) async {
    return DocAnalysisResult(
      fields: const {},
      ocrConfidence: 0,
      faceMatchConfidence: 0,
    );
  }
}
