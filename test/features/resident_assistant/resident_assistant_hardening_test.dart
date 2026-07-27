import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

import 'package:building_management_app/features/resident_assistant/screens/resident_assistant_screen.dart';
import 'package:building_management_app/features/resident_assistant/services/resident_assistant_service.dart';
import 'package:building_management_app/services/ai_actions_service.dart';

class _FakeAiActionsService extends AiActionsService {
  _FakeAiActionsService() : super(Dio());

  @override
  Future<AiActionModerationResponse> approve(String id) async {
    return AiActionModerationResponse(
      action: AiActionRecord(
        id: id,
        actionType: 'create_reservation_request',
        status: 'executed',
        summary: 'Executed',
        result: const {'entity_type': 'amenity_reservation'},
      ),
    );
  }

  @override
  Future<AiActionModerationResponse> reject(String id) async {
    return AiActionModerationResponse(
      action: AiActionRecord(
        id: id,
        actionType: 'create_reservation_request',
        status: 'rejected',
        summary: 'Rejected',
      ),
    );
  }
}

class _FakeResidentAssistantService extends ResidentAssistantService {
  _FakeResidentAssistantService(this.responses) : super(Dio());

  final List<ResidentAssistantChatResponse> responses;
  final List<String> messages = [];
  final List<String?> clientMessageIds = [];

  @override
  Future<ResidentAssistantChatResponse> chat(
    String message, {
    String? sessionId,
    String? clientMessageId,
    List<Map<String, dynamic>> attachments = const [],
  }) async {
    messages.add(message);
    clientMessageIds.add(clientMessageId);
    if (responses.isEmpty) {
      throw StateError('No fake assistant response configured.');
    }
    return responses.removeAt(0);
  }
}

class _ThrowingResidentAssistantService extends ResidentAssistantService {
  _ThrowingResidentAssistantService(this.error) : super(Dio());

  final Object error;

  @override
  Future<ResidentAssistantChatResponse> chat(
    String message, {
    String? sessionId,
    String? clientMessageId,
    List<Map<String, dynamic>> attachments = const [],
  }) async {
    throw error;
  }
}

class _HistoryForbiddenResidentAssistantService
    extends ResidentAssistantService {
  _HistoryForbiddenResidentAssistantService() : super(Dio());

  @override
  Future<List<ResidentAssistantConversation>> listConversations({
    String? search,
    int perPage = 20,
  }) async {
    throw DioException(
      requestOptions: RequestOptions(path: '/building-os/conversations'),
      response: Response(
        requestOptions: RequestOptions(path: '/building-os/conversations'),
        statusCode: 403,
        data: const {'message': 'Forbidden'},
      ),
      type: DioExceptionType.badResponse,
      message: 'Request failed with status code 403',
    );
  }
}

class _FakeResidentAssistantAttachmentPicker
    implements ResidentAssistantAttachmentPicker {
  _FakeResidentAssistantAttachmentPicker({
    this.cameraFile,
    this.galleryFiles = const [],
    this.files = const [],
  });

  final XFile? cameraFile;
  final List<XFile> galleryFiles;
  final List<XFile> files;

  @override
  Future<XFile?> capturePhoto() async => cameraFile;

  @override
  Future<List<XFile>> pickFiles() async => files;

  @override
  Future<List<XFile>> pickImages() async => galleryFiles;
}

class _FakeResidentAssistantAttachmentService
    extends ResidentAssistantAttachmentService {
  _FakeResidentAssistantAttachmentService({this.failFirstUpload = false})
    : super(Dio());

  final bool failFirstUpload;
  int uploadCalls = 0;

  @override
  Future<ResidentAssistantUploadedAttachment> uploadXFile(
    XFile file, {
    String visibility = 'resident',
    String category = 'conversation',
    void Function(int sent, int total)? onSendProgress,
    CancelToken? cancelToken,
  }) async {
    uploadCalls++;
    onSendProgress?.call(1, 2);
    onSendProgress?.call(2, 2);

    if (failFirstUpload && uploadCalls == 1) {
      throw DioException(
        requestOptions: RequestOptions(path: '/documents/upload'),
        error: 'Upload failed',
        type: DioExceptionType.connectionError,
        message: 'Upload failed',
      );
    }

    return ResidentAssistantUploadedAttachment(
      id: 'doc-${uploadCalls}',
      originalName: file.name,
      mimeType: file.name.toLowerCase().endsWith('.pdf')
          ? 'application/pdf'
          : 'image/jpeg',
      downloadUrl: 'https://example.test/${file.name}',
      metadata: const {},
    );
  }
}

Future<void> _pumpScreen(
  WidgetTester tester, {
  required ResidentAssistantService service,
  ResidentAssistantAttachmentService? attachmentService,
  ResidentAssistantAttachmentPicker? attachmentPicker,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        residentAssistantServiceProvider.overrideWith((ref) => service),
        aiActionsServiceProvider.overrideWith((ref) => _FakeAiActionsService()),
        if (attachmentService != null)
          residentAssistantAttachmentServiceProvider.overrideWith(
            (ref) => attachmentService,
          ),
      ],
      child: CupertinoApp(
        home: ResidentAssistantScreen(
          showIntro: false,
          attachmentPicker: attachmentPicker,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('ResidentAssistantScreen hardening', () {
    testWidgets('empty send is ignored', (tester) async {
      final assistant = _FakeResidentAssistantService([
        ResidentAssistantChatResponse(
          answer: 'Hello',
          sources: const [],
          provider: 'fake',
          feature: 'resident_assistant',
        ),
      ]);

      await _pumpScreen(tester, service: assistant);

      await tester.tap(find.byIcon(CupertinoIcons.arrow_up));
      await tester.pumpAndSettle();

      expect(assistant.messages, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('attachment can be removed before send', (tester) async {
      final tempFile = File('${Directory.systemTemp.path}/invoice.pdf')
        ..writeAsStringSync('fake pdf');
      final picker = _FakeResidentAssistantAttachmentPicker(
        files: [XFile(tempFile.path, name: 'invoice.pdf')],
      );

      final assistant = _FakeResidentAssistantService([
        ResidentAssistantChatResponse(
          answer: 'Looks like an invoice.',
          sources: const [],
          provider: 'fake',
          feature: 'resident_assistant',
        ),
      ]);
      final attachmentService = _FakeResidentAssistantAttachmentService();

      await _pumpScreen(
        tester,
        service: assistant,
        attachmentService: attachmentService,
        attachmentPicker: picker,
      );

      await tester.tap(find.byIcon(CupertinoIcons.add));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Files'));
      await tester.pumpAndSettle();
      expect(find.text('invoice.pdf'), findsOneWidget);

      await tester.tap(find.byIcon(CupertinoIcons.xmark_circle_fill));
      await tester.pumpAndSettle();

      expect(find.text('invoice.pdf'), findsNothing);
      expect(attachmentService.uploadCalls, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('upload failure can be retried from the attachment chip', (
      tester,
    ) async {
      final tempFile = File('${Directory.systemTemp.path}/broken.pdf')
        ..writeAsStringSync('fake pdf');
      final picker = _FakeResidentAssistantAttachmentPicker(
        files: [XFile(tempFile.path, name: 'broken.pdf')],
      );

      final assistant = _FakeResidentAssistantService([
        ResidentAssistantChatResponse(
          answer: 'Ready.',
          sources: const [],
          provider: 'fake',
          feature: 'resident_assistant',
        ),
      ]);
      final attachmentService = _FakeResidentAssistantAttachmentService(
        failFirstUpload: true,
      );

      await _pumpScreen(
        tester,
        service: assistant,
        attachmentService: attachmentService,
        attachmentPicker: picker,
      );

      await tester.tap(find.byIcon(CupertinoIcons.add));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Files'));
      await tester.pumpAndSettle();

      expect(find.text('Upload failed'), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.refresh_circled), findsOneWidget);

      await tester.tap(find.byIcon(CupertinoIcons.refresh_circled));
      await tester.pumpAndSettle();

      expect(attachmentService.uploadCalls, 2);
      expect(find.text('Ready for analysis'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('offline send failure surfaces an error state', (tester) async {
      final assistant = _ThrowingResidentAssistantService(
        const SocketException('No internet connection.'),
      );

      await _pumpScreen(tester, service: assistant);

      await tester.enterText(
        find.byType(CupertinoTextField),
        'What is my unit number?',
      );
      await tester.tap(find.byIcon(CupertinoIcons.arrow_up));
      await tester.pumpAndSettle();

      expect(find.textContaining('No internet connection.'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'history bootstrap 403 stays silent and does not block the screen',
      (tester) async {
        final assistant = _HistoryForbiddenResidentAssistantService();

        await _pumpScreen(tester, service: assistant);

        expect(find.byType(CupertinoTextField), findsOneWidget);
        expect(find.byIcon(CupertinoIcons.time_solid), findsOneWidget);
        expect(find.textContaining('DioException'), findsNothing);
        expect(find.textContaining('Forbidden'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('null action metadata does not crash the assistant view', (
      tester,
    ) async {
      final assistant = _FakeResidentAssistantService([
        ResidentAssistantChatResponse(
          answer: 'All good.',
          sources: const [],
          provider: 'fake',
          feature: 'resident_assistant',
          proposedAction: null,
          actionDraft: null,
          visionSummary: 'A clean, legible receipt.',
          ocrText: 'Total: 42.00',
        ),
      ]);

      await _pumpScreen(tester, service: assistant);

      await tester.enterText(
        find.byType(CupertinoTextField),
        'What is this receipt?',
      );
      await tester.tap(find.byIcon(CupertinoIcons.arrow_up));
      await tester.pumpAndSettle();

      expect(assistant.messages, ['What is this receipt?']);
      expect(tester.takeException(), isNull);
    });
  });
}
