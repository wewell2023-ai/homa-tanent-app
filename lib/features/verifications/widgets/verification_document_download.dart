import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../services/documents/document_access_service.dart';
import '../models/verification_models.dart';

/// Downloads a verification document using authenticated API headers.
Future<void> downloadVerificationDocument(
  WidgetRef ref,
  VerificationDocument document,
) async {
  if (document.downloadUrl.isEmpty) return;

  final bytes = await ref
      .read(documentAccessServiceProvider)
      .fetchBytes(document.downloadUrl);

  final file = XFile.fromData(
    bytes,
    name: document.originalName,
    mimeType: document.mimeType,
  );
  await Share.shareXFiles([file], text: document.originalName);
}
