import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'document_capture_service.dart';
import 'image_picker_document_capture_service.dart';

final documentCaptureServiceProvider = Provider<DocumentCaptureService>((ref) {
  return ImagePickerDocumentCaptureService();
});
