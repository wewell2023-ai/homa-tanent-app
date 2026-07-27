import 'package:flutter_test/flutter_test.dart';

import 'package:building_management_app/services/uploads/uploaded_document.dart';

void main() {
  test('uses the API URL before the signed download URL', () {
    final document = UploadedDocument.fromJson({
      'id': 'doc-1',
      'original_name': 'photo.jpg',
      'mime_type': 'image/jpeg',
      'path': 'documents/photo.jpg',
      'url': 'https://api.example.test/documents/photo.jpg',
      'download_url': 'https://api.example.test/documents/photo.jpg?signature=x',
    });

    expect(document.renderUrl, 'https://api.example.test/documents/photo.jpg');
    expect(document.path, 'documents/photo.jpg');
  });

  test('uses the returned download URL when no image URL is supplied', () {
    final document = UploadedDocument.fromJson({
      'id': 'doc-2',
      'original_name': 'lease.pdf',
      'mime_type': 'application/pdf',
      'download_url': 'https://api.example.test/documents/lease.pdf?signature=x',
    });

    expect(document.renderUrl, contains('/documents/lease.pdf'));
  });

  test('rejects an upload response without an id', () {
    expect(
      () => UploadedDocument.fromJson({'mime_type': 'image/jpeg'}),
      throwsFormatException,
    );
  });
}
