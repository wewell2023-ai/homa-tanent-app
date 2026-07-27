import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

import 'package:building_management_app/features/resident_assistant/screens/resident_assistant_screen.dart';
import 'package:building_management_app/features/resident_assistant/services/resident_assistant_service.dart';
import 'package:building_management_app/services/ai_actions_service.dart';

class FakeResidentAssistantService extends ResidentAssistantService {
  FakeResidentAssistantService(this.responses) : super(Dio());

  final List<ResidentAssistantChatResponse> responses;
  final List<String> messages = [];
  final List<String?> clientMessageIds = [];
  final List<List<Map<String, dynamic>>> attachmentCalls = [];

  @override
  Future<ResidentAssistantChatResponse> chat(
    String message, {
    String? sessionId,
    String? clientMessageId,
    List<Map<String, dynamic>> attachments = const [],
  }) async {
    messages.add(message);
    clientMessageIds.add(clientMessageId);
    attachmentCalls.add(attachments);
    if (responses.isEmpty) {
      throw StateError('No fake assistant response configured.');
    }
    return responses.removeAt(0);
  }
}

class FakeResidentAssistantHistoryService extends FakeResidentAssistantService {
  FakeResidentAssistantHistoryService(super.responses);

  @override
  Future<List<ResidentAssistantConversation>> listConversations({
    String? search,
    int perPage = 20,
  }) async {
    return const [];
  }

  @override
  Future<ResidentAssistantConversation> getConversation(String id) {
    throw UnimplementedError();
  }
}

class FakeAiActionsService extends AiActionsService {
  FakeAiActionsService() : super(Dio());

  int approveCalls = 0;
  int rejectCalls = 0;

  @override
  Future<AiActionModerationResponse> approve(String id) async {
    approveCalls++;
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
    rejectCalls++;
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

class FakeResidentAssistantVoiceController
    implements ResidentAssistantVoiceController {
  FakeResidentAssistantVoiceController({
    this.startState = ResidentAssistantVoiceState.listening,
    this.startMessage,
    this.localeOptions = const [
      ResidentAssistantVoiceLocaleOption(
        localeId: 'en_US',
        name: 'English (United States)',
      ),
      ResidentAssistantVoiceLocaleOption(
        localeId: 'fr_FR',
        name: 'French (France)',
      ),
    ],
  });

  ResidentAssistantVoiceState startState;
  String? startMessage;
  final List<ResidentAssistantVoiceLocaleOption> localeOptions;

  int startCalls = 0;
  int stopCalls = 0;
  int cancelCalls = 0;
  ResidentAssistantVoiceState _state = ResidentAssistantVoiceState.idle;
  bool _listening = false;
  void Function(ResidentAssistantVoiceStatus status)? _onStatus;
  void Function(ResidentAssistantVoiceTranscript transcript)? _onTranscript;

  @override
  ResidentAssistantVoiceState get state => _state;

  @override
  bool get isListening => _listening;

  @override
  Future<void> bind({
    required void Function(ResidentAssistantVoiceStatus status) onStatus,
    required void Function(ResidentAssistantVoiceTranscript transcript)
    onTranscript,
  }) async {
    _onStatus = onStatus;
    _onTranscript = onTranscript;
  }

  @override
  Future<ResidentAssistantVoiceState> start() async {
    startCalls++;
    _state = startState;
    _listening = startState == ResidentAssistantVoiceState.listening;
    _onStatus?.call(
      ResidentAssistantVoiceStatus(
        state: startState,
        message: startMessage,
        localeId: localeOptions.isNotEmpty
            ? localeOptions.first.localeId
            : null,
      ),
    );
    return startState;
  }

  @override
  Future<void> stop() async {
    stopCalls++;
    _listening = false;
    _state = ResidentAssistantVoiceState.ready;
    _onStatus?.call(
      ResidentAssistantVoiceStatus(
        state: ResidentAssistantVoiceState.ready,
        message: 'Dictation ready to edit.',
      ),
    );
  }

  @override
  Future<void> cancel() async {
    cancelCalls++;
    _listening = false;
    _state = ResidentAssistantVoiceState.idle;
    _onStatus?.call(
      const ResidentAssistantVoiceStatus(
        state: ResidentAssistantVoiceState.idle,
      ),
    );
  }

  @override
  Future<List<ResidentAssistantVoiceLocaleOption>> locales() async {
    return localeOptions;
  }

  @override
  void dispose() {}

  void emitTranscript(String text, {bool finalResult = false}) {
    _onTranscript?.call(
      ResidentAssistantVoiceTranscript(text: text, finalResult: finalResult),
    );
    if (finalResult) {
      _listening = false;
      _state = ResidentAssistantVoiceState.ready;
      _onStatus?.call(
        const ResidentAssistantVoiceStatus(
          state: ResidentAssistantVoiceState.ready,
          message: 'Dictation ready to edit.',
        ),
      );
    }
  }
}

class FlakyResidentAssistantService extends ResidentAssistantService {
  FlakyResidentAssistantService(this.response) : super(Dio());

  final ResidentAssistantChatResponse response;
  final List<String> messages = [];
  bool _shouldThrow = true;

  @override
  Future<ResidentAssistantChatResponse> chat(
    String message, {
    String? sessionId,
    String? clientMessageId,
    List<Map<String, dynamic>> attachments = const [],
  }) async {
    messages.add(message);
    if (_shouldThrow) {
      _shouldThrow = false;
      throw StateError('Temporary assistant failure.');
    }
    return response;
  }
}

class FakeResidentAssistantAttachmentPicker
    implements ResidentAssistantAttachmentPicker {
  FakeResidentAssistantAttachmentPicker({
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

class FakeResidentAssistantAttachmentService
    extends ResidentAssistantAttachmentService {
  FakeResidentAssistantAttachmentService(this.uploadedAttachments)
    : super(Dio());

  final List<ResidentAssistantUploadedAttachment> uploadedAttachments;
  final List<XFile> uploads = [];
  final List<double> progressValues = [];

  @override
  Future<ResidentAssistantUploadedAttachment> uploadXFile(
    XFile file, {
    String visibility = 'resident',
    String category = 'conversation',
    void Function(int sent, int total)? onSendProgress,
    CancelToken? cancelToken,
  }) async {
    uploads.add(file);
    onSendProgress?.call(1, 2);
    progressValues.add(0.5);
    onSendProgress?.call(2, 2);
    if (uploadedAttachments.isEmpty) {
      return ResidentAssistantUploadedAttachment(
        id: 'doc-${file.name}',
        originalName: file.name,
        mimeType: _mimeTypeForName(file.name),
        downloadUrl: 'https://example.test/${file.name}',
        metadata: const {},
      );
    }

    return uploadedAttachments.removeAt(0);
  }

  String _mimeTypeForName(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }
}

class TestNavigatorObserver extends NavigatorObserver {
  int popCount = 0;

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    popCount++;
    super.didPop(route, previousRoute);
  }
}

class EmbeddedResidentAssistantRouteHost extends StatefulWidget {
  const EmbeddedResidentAssistantRouteHost({super.key, required this.child});

  final Widget child;

  @override
  State<EmbeddedResidentAssistantRouteHost> createState() =>
      _EmbeddedResidentAssistantRouteHostState();
}

class _EmbeddedResidentAssistantRouteHostState
    extends State<EmbeddedResidentAssistantRouteHost> {
  bool _pushed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_pushed) return;
    _pushed = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(
        context,
      ).push(CupertinoPageRoute<void>(builder: (context) => widget.child));
    });
  }

  @override
  Widget build(BuildContext context) {
    return const CupertinoPageScaffold(child: SizedBox.expand());
  }
}

void main() {
  Future<void> pumpEmbeddedAssistant(
    WidgetTester tester, {
    required ResidentAssistantService assistant,
    TestNavigatorObserver? observer,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          residentAssistantServiceProvider.overrideWith((ref) => assistant),
          aiActionsServiceProvider.overrideWith(
            (ref) => FakeAiActionsService(),
          ),
        ],
        child: CupertinoApp(
          navigatorObservers: observer == null ? const [] : [observer],
          home: const EmbeddedResidentAssistantRouteHost(
            child: ResidentAssistantScreen(embedded: true, showIntro: false),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pumpAndSettle();
  }

  double sheetOffset(WidgetTester tester) {
    final transform = tester.widget<Transform>(
      find.byKey(const Key('building_os_sheet_transform')),
    );
    return transform.transform.storage[13];
  }

  testWidgets('resident assistant renders a compact empty state', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          residentAssistantServiceProvider.overrideWith(
            (ref) => FakeResidentAssistantHistoryService(const []),
          ),
          aiActionsServiceProvider.overrideWith(
            (ref) => FakeAiActionsService(),
          ),
        ],
        child: const CupertinoApp(
          home: ResidentAssistantScreen(showIntro: false),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Building OS'), findsOneWidget);
    expect(
      find.byKey(const Key('resident_assistant_message_list')),
      findsOneWidget,
    );
    expect(find.text('Reserve an amenity'), findsNothing);
    expect(find.text('Visitor parking'), findsNothing);
    expect(find.text('Find a document'), findsNothing);
    expect(find.text('Report an issue'), findsNothing);
    expect(find.text('Explore everything'), findsNothing);
    expect(find.text('What I can help with'), findsNothing);
    expect(find.text('Reservations'), findsNothing);
    expect(find.byType(CupertinoTextField), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('chat messages use compact bubbles and keep sources secondary', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    const answer =
        'This is a deliberately long assistant response that should wrap naturally inside a conversational bubble without reserving the full screen width.';
    final assistant = FakeResidentAssistantService([
      const ResidentAssistantChatResponse(
        answer: answer,
        sources: [
          {
            'title': 'Pool policy',
            'category_name': 'Amenities',
            'date': '2026-07-22',
            'id': 'internal-source-id',
          },
        ],
        provider: 'internal-provider',
        feature: 'internal-feature',
      ),
    ]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          residentAssistantServiceProvider.overrideWith((ref) => assistant),
          aiActionsServiceProvider.overrideWith(
            (ref) => FakeAiActionsService(),
          ),
        ],
        child: const CupertinoApp(
          home: ResidentAssistantScreen(showIntro: false),
        ),
      ),
    );

    await tester.enterText(find.byType(CupertinoTextField), 'hi');
    await tester.tap(find.byIcon(CupertinoIcons.arrow_up));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));

    final userBubble = find
        .ancestor(of: find.text('hi'), matching: find.byType(ConstrainedBox))
        .first;
    expect(tester.getSize(userBubble).width, lessThan(390 * 0.5));
    final assistantText = find.textContaining('This is a deliberately long');
    expect(assistantText, findsOneWidget);
    expect(tester.getSize(assistantText).height, greaterThan(28));
    expect(find.text('Sources'), findsOneWidget);
    expect(find.text('You'), findsNothing);
    expect(find.text('Homa'), findsNothing);
    expect(find.text('internal-provider'), findsNothing);
    expect(find.text('internal-source-id'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('chat bubble text preserves Persian and RTL layout', (
    tester,
  ) async {
    const answer = 'سلام رضا! چطور می‌توانم کمک کنم؟';
    final assistant = FakeResidentAssistantService([
      const ResidentAssistantChatResponse(
        answer: answer,
        sources: [],
        provider: 'resident-workflow',
        feature: 'resident_assistant',
      ),
    ]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          residentAssistantServiceProvider.overrideWith((ref) => assistant),
          aiActionsServiceProvider.overrideWith(
            (ref) => FakeAiActionsService(),
          ),
        ],
        child: const CupertinoApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: ResidentAssistantScreen(showIntro: false),
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(CupertinoTextField), 'سلام');
    await tester.tap(find.byIcon(CupertinoIcons.arrow_up));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));

    expect(find.text('سلام'), findsOneWidget);
    expect(find.text(answer), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('composer plus opens the attachment sheet', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          residentAssistantServiceProvider.overrideWith(
            (ref) => FakeResidentAssistantHistoryService(const []),
          ),
          aiActionsServiceProvider.overrideWith(
            (ref) => FakeAiActionsService(),
          ),
        ],
        child: const CupertinoApp(
          home: ResidentAssistantScreen(showIntro: false),
        ),
      ),
    );

    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(CupertinoIcons.add));
    await tester.pumpAndSettle();

    expect(find.text('Attach'), findsOneWidget);
    expect(find.text('Camera'), findsOneWidget);
    expect(find.text('Gallery'), findsOneWidget);
    expect(find.text('Files'), findsOneWidget);
    expect(find.text('Reserve Amenity'), findsNothing);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('history button opens the conversation sheet', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          residentAssistantServiceProvider.overrideWith(
            (ref) => FakeResidentAssistantHistoryService(const []),
          ),
          aiActionsServiceProvider.overrideWith(
            (ref) => FakeAiActionsService(),
          ),
        ],
        child: const CupertinoApp(
          home: ResidentAssistantScreen(showIntro: false),
        ),
      ),
    );

    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(CupertinoIcons.time_solid));
    await tester.pumpAndSettle();

    expect(find.text('Conversation history'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('inline suggestion rail appears on focus and inserts a prompt', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          residentAssistantServiceProvider.overrideWith(
            (ref) => FakeResidentAssistantHistoryService(const []),
          ),
          aiActionsServiceProvider.overrideWith(
            (ref) => FakeAiActionsService(),
          ),
        ],
        child: const CupertinoApp(
          home: ResidentAssistantScreen(showIntro: false),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Reserve Amenity'), findsNothing);

    await tester.tap(find.byType(CupertinoTextField));
    await tester.pumpAndSettle();

    expect(find.text('Reserve Amenity'), findsOneWidget);
    expect(find.text('Visitor Parking'), findsOneWidget);

    await tester.tap(find.text('Visitor Parking'));
    await tester.pumpAndSettle();

    final field = tester.widget<CupertinoTextField>(
      find.byType(CupertinoTextField),
    );
    expect(field.controller?.text, 'I need a visitor parking pass.');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'resident assistant composer uses internal directional text padding',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            residentAssistantServiceProvider.overrideWith(
              (ref) => FakeResidentAssistantHistoryService(const []),
            ),
            aiActionsServiceProvider.overrideWith(
              (ref) => FakeAiActionsService(),
            ),
          ],
          child: const CupertinoApp(
            home: ResidentAssistantScreen(showIntro: false),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final field = tester.widget<CupertinoTextField>(
        find.byType(CupertinoTextField),
      );
      expect(
        field.padding,
        const EdgeInsetsDirectional.fromSTEB(18, 14, 18, 14),
      );

      await tester.enterText(find.byType(CupertinoTextField), 'Hi Reza');
      await tester.pump();

      expect(find.text('Hi Reza'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'resident assistant composer keeps directional padding for RTL and multiline text',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            residentAssistantServiceProvider.overrideWith(
              (ref) => FakeResidentAssistantHistoryService(const []),
            ),
            aiActionsServiceProvider.overrideWith(
              (ref) => FakeAiActionsService(),
            ),
          ],
          child: CupertinoApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(1.4),
              ),
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: child!,
              ),
            ),
            home: const ResidentAssistantScreen(showIntro: false),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final field = tester.widget<CupertinoTextField>(
        find.byType(CupertinoTextField),
      );
      expect(
        field.padding,
        const EdgeInsetsDirectional.fromSTEB(18, 14, 18, 14),
      );

      await tester.enterText(
        find.byType(CupertinoTextField),
        'سلام رضا\nچطور می‌توانم کمک کنم؟',
      );
      await tester.pump();

      expect(find.text('سلام رضا\nچطور می‌توانم کمک کنم؟'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('resident assistant keeps the session across turns', (
    tester,
  ) async {
    final assistant = FakeResidentAssistantService([
      ResidentAssistantChatResponse(
        answer: 'What time would you like to reserve it?',
        sources: const [],
        provider: 'resident-workflow',
        feature: 'resident_assistant',
        sessionId: 'session-1',
        actionDraft: ResidentAssistantActionDraft(
          actionType: 'create_reservation_request',
          requestType: null,
          items: const [],
          payload: const <String, dynamic>{
            'amenity_id': 'amenity-1',
            'date': '2026-07-05',
          },
          missingSlots: const ['start', 'end', 'guests'],
          confidence: 0.4,
          summary: 'Party Room reservation',
          displaySlots: const [],
          summaryLines: const ['Party Room', 'Tomorrow'],
          confirmationRequired: false,
          question: 'What time would you like to reserve it?',
          status: 'collecting',
        ),
      ),
      ResidentAssistantChatResponse(
        answer: 'How many guests should I plan for?',
        sources: const [],
        provider: 'resident-workflow',
        feature: 'resident_assistant',
        sessionId: 'session-1',
        actionDraft: ResidentAssistantActionDraft(
          actionType: 'create_reservation_request',
          requestType: null,
          items: const [],
          payload: const <String, dynamic>{
            'amenity_id': 'amenity-1',
            'date': '2026-07-05',
            'start': '2026-07-05T19:00:00.000Z',
            'end': '2026-07-05T22:00:00.000Z',
          },
          missingSlots: const ['guests'],
          confidence: 0.8,
          summary: 'Party Room reservation',
          displaySlots: const [],
          summaryLines: const ['Party Room', 'Tomorrow', '7:00 PM - 10:00 PM'],
          confirmationRequired: false,
          question: 'How many guests should I plan for?',
          status: 'collecting',
        ),
      ),
      ResidentAssistantChatResponse(
        answer: 'Summary ready.',
        sources: const [],
        provider: 'resident-workflow',
        feature: 'resident_assistant',
        sessionId: 'session-1',
        actionDraft: ResidentAssistantActionDraft(
          actionType: 'create_reservation_request',
          requestType: null,
          items: const [],
          payload: const <String, dynamic>{
            'amenity_id': 'amenity-1',
            'date': '2026-07-05',
            'start': '2026-07-05T19:00:00.000Z',
            'end': '2026-07-05T22:00:00.000Z',
            'guests': 12,
          },
          missingSlots: const [],
          confidence: 1,
          summary: 'Party Room · Tomorrow · 7:00 PM - 10:00 PM · 12 guests',
          displaySlots: const [],
          summaryLines: const [
            'Party Room',
            'Tomorrow',
            '7:00 PM - 10:00 PM',
            '12 guests',
          ],
          confirmationRequired: true,
          question: 'Confirm this reservation?',
          status: 'awaiting_confirmation',
        ),
      ),
    ]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          residentAssistantServiceProvider.overrideWith((ref) => assistant),
          aiActionsServiceProvider.overrideWith(
            (ref) => FakeAiActionsService(),
          ),
        ],
        child: const CupertinoApp(
          home: ResidentAssistantScreen(showIntro: false),
        ),
      ),
    );

    await tester.enterText(
      find.byType(CupertinoTextField),
      'Book the party room tomorrow.',
    );
    await tester.tap(find.byIcon(CupertinoIcons.arrow_up));
    await tester.pumpAndSettle();
    expect(assistant.messages, ['Book the party room tomorrow.']);

    await tester.enterText(find.byType(CupertinoTextField), '7 to 10 PM');
    await tester.tap(find.byIcon(CupertinoIcons.arrow_up));
    await tester.pumpAndSettle();
    expect(assistant.messages, ['Book the party room tomorrow.', '7 to 10 PM']);

    await tester.enterText(find.byType(CupertinoTextField), '12');
    await tester.tap(find.byIcon(CupertinoIcons.arrow_up));
    await tester.pumpAndSettle();
    expect(assistant.messages, [
      'Book the party room tomorrow.',
      '7 to 10 PM',
      '12',
    ]);

    expect(tester.takeException(), isNull);
  });

  testWidgets('resident assistant accepts cancel as a follow-up command', (
    tester,
  ) async {
    final assistant = FakeResidentAssistantService([
      ResidentAssistantChatResponse(
        answer: 'What time would you like to reserve it?',
        sources: const [],
        provider: 'resident-workflow',
        feature: 'resident_assistant',
        sessionId: 'session-2',
      ),
      ResidentAssistantChatResponse(
        answer: 'I canceled that request.',
        sources: const [],
        provider: 'resident-workflow',
        feature: 'resident_assistant',
        sessionId: 'session-2',
      ),
    ]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          residentAssistantServiceProvider.overrideWith((ref) => assistant),
          aiActionsServiceProvider.overrideWith(
            (ref) => FakeAiActionsService(),
          ),
        ],
        child: const CupertinoApp(
          home: ResidentAssistantScreen(showIntro: false),
        ),
      ),
    );

    await tester.enterText(
      find.byType(CupertinoTextField),
      'Book the gym tomorrow.',
    );
    await tester.tap(find.byIcon(CupertinoIcons.arrow_up));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(CupertinoTextField), 'Cancel');
    await tester.tap(find.byIcon(CupertinoIcons.arrow_up));
    await tester.pumpAndSettle();

    expect(assistant.messages, ['Book the gym tomorrow.', 'Cancel']);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'resident assistant renders service request confirmation details',
    (tester) async {
      final assistant = FakeResidentAssistantService([
        ResidentAssistantChatResponse(
          answer: 'Confirm this service request?',
          sources: const [],
          provider: 'resident-workflow',
          feature: 'resident_assistant',
          sessionId: 'session-3',
          actionDraft: ResidentAssistantActionDraft(
            actionType: 'create_service_request',
            requestType: 'access',
            items: const [],
            payload: const <String, dynamic>{
              'type': 'access',
              'subject': 'Key fob request',
              'body': 'My key fob stopped working.',
            },
            missingSlots: const [],
            confidence: 1,
            summary: 'Access request · Key fob request',
            displaySlots: const [
              {'label': 'Type', 'value': 'Access'},
              {'label': 'Subject', 'value': 'Key fob request'},
            ],
            summaryLines: const ['Access', 'Key fob request'],
            confirmationRequired: true,
            question: 'Confirm this service request?',
            status: 'awaiting_confirmation',
          ),
        ),
      ]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            residentAssistantServiceProvider.overrideWith((ref) => assistant),
            aiActionsServiceProvider.overrideWith(
              (ref) => FakeAiActionsService(),
            ),
          ],
          child: const CupertinoApp(
            home: ResidentAssistantScreen(showIntro: false),
          ),
        ),
      );

      await tester.enterText(
        find.byType(CupertinoTextField),
        'I need a new key fob.',
      );
      await tester.tap(find.byIcon(CupertinoIcons.arrow_up));
      await tester.pumpAndSettle();

      expect(find.text('Access request'), findsOneWidget);
      expect(find.text('Key fob request'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('resident assistant renders personal operation lookups', (
    tester,
  ) async {
    final assistant = FakeResidentAssistantService([
      ResidentAssistantChatResponse(
        answer: 'Here is what I found.',
        sources: const [],
        provider: 'resident-workflow',
        feature: 'resident_assistant',
        sessionId: 'session-4',
        actionDraft: ResidentAssistantActionDraft(
          actionType: 'manage_resident_operation',
          operationType: 'reservation_lookup',
          entityType: 'reservation',
          payload: const <String, dynamic>{},
          items: const [
            {
              'entity_type': 'amenity_reservation',
              'entity_id': 'reservation-1',
              'title': 'Party Room',
              'subtitle': 'Friday · 7:00 PM - 10:00 PM',
              'status': 'confirmed',
            },
          ],
          selectedItem: null,
          missingSlots: const [],
          confidence: 1,
          summary: 'Your reservations',
          displaySlots: const [],
          summaryLines: const [
            'Party Room · Friday · 7:00 PM - 10:00 PM · Confirmed',
          ],
          confirmationRequired: false,
          question: 'Which reservation would you like to manage?',
          status: 'displaying',
        ),
      ),
    ]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          residentAssistantServiceProvider.overrideWith((ref) => assistant),
          aiActionsServiceProvider.overrideWith(
            (ref) => FakeAiActionsService(),
          ),
        ],
        child: const CupertinoApp(
          home: ResidentAssistantScreen(showIntro: false),
        ),
      ),
    );

    await tester.enterText(
      find.byType(CupertinoTextField),
      'What reservations do I have?',
    );
    await tester.tap(find.byIcon(CupertinoIcons.arrow_up));
    await tester.pumpAndSettle();

    expect(find.text('My reservations'), findsOneWidget);
    expect(
      find.text('Party Room · Friday · 7:00 PM - 10:00 PM · Confirmed'),
      findsOneWidget,
    );
    expect(find.text('Confirm'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'resident assistant can move a reservation through confirmation',
    (tester) async {
      final assistant = FakeResidentAssistantService([
        ResidentAssistantChatResponse(
          answer: 'Which reservation would you like to change?',
          sources: const [],
          provider: 'resident-workflow',
          feature: 'resident_assistant',
          sessionId: 'session-5',
          actionDraft: ResidentAssistantActionDraft(
            actionType: 'manage_resident_operation',
            operationType: 'reservation_reschedule',
            entityType: 'amenity_reservation',
            payload: const <String, dynamic>{},
            items: const [
              {
                'entity_type': 'amenity_reservation',
                'entity_id': 'reservation-1',
                'title': 'Party Room',
                'subtitle': 'Tomorrow · 7:00 PM - 10:00 PM',
                'status': 'confirmed',
              },
            ],
            selectedItem: null,
            missingSlots: const [],
            confidence: 1,
            summary: 'Reservation',
            displaySlots: const [],
            summaryLines: const [
              'Party Room · Tomorrow · 7:00 PM - 10:00 PM · confirmed',
            ],
            confirmationRequired: false,
            question: 'Which reservation would you like to change?',
            status: 'collecting',
          ),
        ),
        ResidentAssistantChatResponse(
          answer: 'Confirm this update?',
          sources: const [],
          provider: 'resident-workflow',
          feature: 'resident_assistant',
          sessionId: 'session-5',
          actionDraft: ResidentAssistantActionDraft(
            actionType: 'manage_resident_operation',
            operationType: 'reservation_reschedule',
            entityType: 'amenity_reservation',
            entityId: 'reservation-1',
            payload: const <String, dynamic>{
              'entity_id': 'reservation-1',
              'entity_type': 'amenity_reservation',
              'date': '2026-07-10',
            },
            items: const [
              {
                'entity_type': 'amenity_reservation',
                'entity_id': 'reservation-1',
                'title': 'Party Room',
                'subtitle': 'Tomorrow · 7:00 PM - 10:00 PM',
                'status': 'confirmed',
              },
            ],
            selectedItem: const {
              'entity_type': 'amenity_reservation',
              'entity_id': 'reservation-1',
              'title': 'Party Room',
              'subtitle': 'Tomorrow · 7:00 PM - 10:00 PM',
              'status': 'confirmed',
            },
            missingSlots: const [],
            confidence: 1,
            summary: 'Reservation',
            displaySlots: const [],
            summaryLines: const [
              'Party Room · Tomorrow · 7:00 PM - 10:00 PM · confirmed',
            ],
            confirmationRequired: true,
            question: 'Confirm this update?',
            status: 'awaiting_confirmation',
          ),
        ),
        ResidentAssistantChatResponse(
          answer: 'I prepared that request for approval.',
          sources: const [],
          provider: 'resident-workflow',
          feature: 'resident_assistant',
          sessionId: 'session-5',
          proposedAction: ProposedAiAction(
            id: 'action-1',
            actionType: 'manage_resident_operation',
            status: 'awaiting_approval',
            summary: 'Reservation',
          ),
        ),
      ]);

      final fakeActions = FakeAiActionsService();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            residentAssistantServiceProvider.overrideWith((ref) => assistant),
            aiActionsServiceProvider.overrideWith((ref) => fakeActions),
          ],
          child: const CupertinoApp(
            home: ResidentAssistantScreen(showIntro: false),
          ),
        ),
      );

      await tester.enterText(
        find.byType(CupertinoTextField),
        'Move my booking to Friday.',
      );
      await tester.tap(find.byIcon(CupertinoIcons.arrow_up));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(CupertinoTextField), 'Yes');
      await tester.tap(find.byIcon(CupertinoIcons.arrow_up));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Approve'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(fakeActions.approveCalls, 1);
      expect(assistant.messages, [
        'Move my booking to Friday.',
        'Yes',
        'Confirm',
      ]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('voice button starts listening and surfaces active state', (
    tester,
  ) async {
    final voice = FakeResidentAssistantVoiceController();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          residentAssistantServiceProvider.overrideWith(
            (ref) => FakeResidentAssistantService([
              ResidentAssistantChatResponse(
                answer: 'Ready.',
                sources: const [],
                provider: 'resident-workflow',
                feature: 'resident_assistant',
                sessionId: 'voice-session',
              ),
            ]),
          ),
          aiActionsServiceProvider.overrideWith(
            (ref) => FakeAiActionsService(),
          ),
        ],
        child: CupertinoApp(
          home: ResidentAssistantScreen(
            showIntro: false,
            voiceController: voice,
          ),
        ),
      ),
    );

    await tester.tap(find.byIcon(CupertinoIcons.mic_fill));
    await tester.pump();

    expect(voice.startCalls, 1);
    expect(find.byIcon(CupertinoIcons.stop_fill), findsOneWidget);
    expect(find.textContaining('Listening'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('permission denied state is shown clearly', (tester) async {
    final voice = FakeResidentAssistantVoiceController(
      startState: ResidentAssistantVoiceState.permissionDenied,
      startMessage: 'Microphone permission was denied.',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          residentAssistantServiceProvider.overrideWith(
            (ref) => FakeResidentAssistantService(const []),
          ),
          aiActionsServiceProvider.overrideWith(
            (ref) => FakeAiActionsService(),
          ),
        ],
        child: CupertinoApp(
          home: ResidentAssistantScreen(
            showIntro: false,
            voiceController: voice,
          ),
        ),
      ),
    );

    await tester.tap(find.byIcon(CupertinoIcons.mic_fill));
    await tester.pump();

    expect(find.text('Microphone permission was denied.'), findsOneWidget);
    expect(find.byIcon(CupertinoIcons.mic_fill), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('recognized text updates the composer and remains editable', (
    tester,
  ) async {
    final voice = FakeResidentAssistantVoiceController();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          residentAssistantServiceProvider.overrideWith(
            (ref) => FakeResidentAssistantService(const []),
          ),
          aiActionsServiceProvider.overrideWith(
            (ref) => FakeAiActionsService(),
          ),
        ],
        child: CupertinoApp(
          home: ResidentAssistantScreen(
            showIntro: false,
            voiceController: voice,
          ),
        ),
      ),
    );

    await tester.tap(find.byIcon(CupertinoIcons.mic_fill));
    await tester.pump();
    voice.emitTranscript(
      'I want to reserve the party room',
      finalResult: false,
    );
    await tester.pump();

    final field = tester.widget<CupertinoTextField>(
      find.byType(CupertinoTextField),
    );
    expect(field.controller?.text, 'I want to reserve the party room');

    voice.emitTranscript(
      'I want to reserve the party room tomorrow',
      finalResult: true,
    );
    await tester.pump(const Duration(milliseconds: 260));

    await tester.enterText(
      find.byType(CupertinoTextField),
      'I want to reserve the party room tomorrow at 7 PM',
    );
    await tester.pump();

    final updatedField = tester.widget<CupertinoTextField>(
      find.byType(CupertinoTextField),
    );
    expect(
      updatedField.controller?.text,
      'I want to reserve the party room tomorrow at 7 PM',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'sending after voice uses the existing resident assistant pipeline',
    (tester) async {
      final voice = FakeResidentAssistantVoiceController();
      final assistant = FakeResidentAssistantService([
        ResidentAssistantChatResponse(
          answer: 'I can help with that.',
          sources: const [],
          provider: 'resident-workflow',
          feature: 'resident_assistant',
          sessionId: 'voice-session-send',
        ),
      ]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            residentAssistantServiceProvider.overrideWith((ref) => assistant),
            aiActionsServiceProvider.overrideWith(
              (ref) => FakeAiActionsService(),
            ),
          ],
          child: CupertinoApp(
            home: ResidentAssistantScreen(
              showIntro: false,
              voiceController: voice,
            ),
          ),
        ),
      );

      await tester.tap(find.byIcon(CupertinoIcons.mic_fill));
      await tester.pump();
      voice.emitTranscript('Book the party room tomorrow', finalResult: true);
      await tester.pump(const Duration(milliseconds: 260));

      await tester.tap(find.byIcon(CupertinoIcons.arrow_up));
      await tester.pumpAndSettle();

      expect(assistant.messages, ['Book the party room tomorrow']);
      expect(assistant.clientMessageIds.single, isNotNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('streaming reveal and retry still work after the voice changes', (
    tester,
  ) async {
    final assistant = FlakyResidentAssistantService(
      ResidentAssistantChatResponse(
        answer: 'Streaming output still completes correctly.',
        sources: const [],
        provider: 'resident-workflow',
        feature: 'resident_assistant',
        sessionId: 'streaming-session',
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          residentAssistantServiceProvider.overrideWith((ref) => assistant),
          aiActionsServiceProvider.overrideWith(
            (ref) => FakeAiActionsService(),
          ),
        ],
        child: const CupertinoApp(
          home: ResidentAssistantScreen(showIntro: false),
        ),
      ),
    );

    await tester.enterText(
      find.byType(CupertinoTextField),
      'Show me the latest reservation updates.',
    );
    await tester.tap(find.byIcon(CupertinoIcons.arrow_up));
    await tester.pump(const Duration(milliseconds: 120));

    expect(
      find.text('Streaming output still completes correctly.'),
      findsNothing,
    );

    expect(assistant.messages, ['Show me the latest reservation updates.']);

    await tester.enterText(
      find.byType(CupertinoTextField),
      'Show me the latest reservation updates.',
    );
    await tester.tap(find.byIcon(CupertinoIcons.arrow_up));
    await tester.pumpAndSettle();

    expect(assistant.messages, [
      'Show me the latest reservation updates.',
      'Show me the latest reservation updates.',
    ]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('attachment picker uploads a camera photo into the composer', (
    tester,
  ) async {
    final cameraFile = File('${Directory.systemTemp.path}/camera.jpg')
      ..writeAsBytesSync(List<int>.filled(16, 1));
    final picker = FakeResidentAssistantAttachmentPicker(
      cameraFile: XFile(cameraFile.path, name: 'camera.jpg'),
    );
    final attachmentService = FakeResidentAssistantAttachmentService(const []);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          residentAssistantAttachmentServiceProvider.overrideWith(
            (ref) => attachmentService,
          ),
          aiActionsServiceProvider.overrideWith(
            (ref) => FakeAiActionsService(),
          ),
        ],
        child: CupertinoApp(
          home: ResidentAssistantScreen(
            showIntro: false,
            attachmentPicker: picker,
          ),
        ),
      ),
    );

    await tester.tap(find.byIcon(CupertinoIcons.add));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Camera'));
    await tester.pumpAndSettle();

    expect(attachmentService.uploads, hasLength(1));
    expect(find.text('camera.jpg'), findsOneWidget);
    expect(find.text('Ready for analysis'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('send after attachment uses the resident assistant pipeline', (
    tester,
  ) async {
    final documentFile = File('${Directory.systemTemp.path}/invoice.pdf')
      ..writeAsBytesSync(List<int>.filled(24, 2));
    final picker = FakeResidentAssistantAttachmentPicker(
      files: [XFile(documentFile.path, name: 'invoice.pdf')],
    );
    final assistant = FakeResidentAssistantService([
      ResidentAssistantChatResponse(
        answer: 'This looks like an invoice.',
        sources: const [],
        provider: 'resident-workflow',
        feature: 'resident_assistant',
        sessionId: 'attachment-session',
      ),
    ]);
    final attachmentService = FakeResidentAssistantAttachmentService(const []);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          residentAssistantServiceProvider.overrideWith((ref) => assistant),
          residentAssistantAttachmentServiceProvider.overrideWith(
            (ref) => attachmentService,
          ),
          aiActionsServiceProvider.overrideWith(
            (ref) => FakeAiActionsService(),
          ),
        ],
        child: CupertinoApp(
          home: ResidentAssistantScreen(
            showIntro: false,
            attachmentPicker: picker,
          ),
        ),
      ),
    );

    await tester.tap(find.byIcon(CupertinoIcons.add));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Files'));
    await tester.pumpAndSettle();

    expect(find.text('invoice.pdf'), findsOneWidget);

    await tester.enterText(
      find.byType(CupertinoTextField),
      'What is this invoice?',
    );
    await tester.tap(find.byIcon(CupertinoIcons.arrow_up));
    await tester.pumpAndSettle();

    expect(assistant.messages, ['What is this invoice?']);
    expect(assistant.attachmentCalls, hasLength(1));
    expect(assistant.attachmentCalls.single, isNotEmpty);
    expect(assistant.attachmentCalls.single.single['document_id'], isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'resident assistant keeps header and composer fixed while messages scroll',
    (tester) async {
      final assistant = FakeResidentAssistantService(
        List<ResidentAssistantChatResponse>.generate(
          8,
          (index) => ResidentAssistantChatResponse(
            answer: 'Assistant response #$index',
            sources: const [],
            provider: 'resident-workflow',
            feature: 'resident_assistant',
            sessionId: 'session-scroll-$index',
          ),
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            residentAssistantServiceProvider.overrideWith((ref) => assistant),
            aiActionsServiceProvider.overrideWith(
              (ref) => FakeAiActionsService(),
            ),
          ],
          child: const CupertinoApp(
            home: ResidentAssistantScreen(showIntro: false),
          ),
        ),
      );

      await tester.pumpAndSettle();

      for (var i = 0; i < 8; i++) {
        await tester.enterText(find.byType(CupertinoTextField), 'Message $i');
        await tester.tap(find.byIcon(CupertinoIcons.arrow_up));
        await tester.pumpAndSettle();
      }

      expect(
        find.byKey(const Key('resident_assistant_message_list')),
        findsOneWidget,
      );
      expect(find.byIcon(CupertinoIcons.xmark), findsOneWidget);
      expect(
        find.byKey(const Key('resident_assistant_composer')),
        findsOneWidget,
      );

      await tester.drag(
        find.byKey(const Key('resident_assistant_message_list')),
        const Offset(0, -220),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(CupertinoIcons.xmark), findsOneWidget);
      expect(
        find.byKey(const Key('resident_assistant_composer')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('resident assistant composer respects keyboard inset padding', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.viewInsets = FakeViewPadding.zero;
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          residentAssistantServiceProvider.overrideWith(
            (ref) => FakeResidentAssistantHistoryService(const []),
          ),
          aiActionsServiceProvider.overrideWith(
            (ref) => FakeAiActionsService(),
          ),
        ],
        child: const CupertinoApp(
          home: ResidentAssistantScreen(showIntro: false),
        ),
      ),
    );

    await tester.pumpAndSettle();

    final bottomPadding =
        (tester
                    .widget<ListView>(
                      find.byKey(const Key('resident_assistant_message_list')),
                    )
                    .padding
                as EdgeInsets)
            .bottom;
    expect(bottomPadding, greaterThanOrEqualTo(320.0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('downward drag on the handle dismisses the embedded sheet', (
    tester,
  ) async {
    final observer = TestNavigatorObserver();
    await pumpEmbeddedAssistant(
      tester,
      assistant: FakeResidentAssistantHistoryService(const []),
      observer: observer,
    );

    final handleGesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('building_os_drag_handle'))),
    );
    await handleGesture.moveBy(const Offset(0, 140));
    await tester.pump();
    await handleGesture.moveBy(const Offset(0, 140));
    await tester.pump();
    await handleGesture.up();

    await tester.pumpAndSettle();

    expect(find.byType(ResidentAssistantScreen), findsNothing);
    expect(observer.popCount, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('downward drag on the title area dismisses the embedded sheet', (
    tester,
  ) async {
    final observer = TestNavigatorObserver();
    await pumpEmbeddedAssistant(
      tester,
      assistant: FakeResidentAssistantHistoryService(const []),
      observer: observer,
    );

    await tester.drag(find.text('Building OS'), const Offset(0, 260));
    await tester.pumpAndSettle();

    expect(find.byType(ResidentAssistantScreen), findsNothing);
    expect(observer.popCount, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('downward drag on empty header space dismisses the sheet', (
    tester,
  ) async {
    final observer = TestNavigatorObserver();
    await pumpEmbeddedAssistant(
      tester,
      assistant: FakeResidentAssistantHistoryService(const []),
      observer: observer,
    );

    final headerRect = tester.getRect(
      find.byKey(const Key('building_os_header_drag_region')),
    );
    await tester.dragFrom(
      Offset(headerRect.center.dx, headerRect.top + 4),
      const Offset(0, 260),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ResidentAssistantScreen), findsNothing);
    expect(observer.popCount, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('short header drag snaps the embedded sheet back', (
    tester,
  ) async {
    final observer = TestNavigatorObserver();
    await pumpEmbeddedAssistant(
      tester,
      assistant: FakeResidentAssistantHistoryService(const []),
      observer: observer,
    );

    final handleGesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('building_os_drag_handle'))),
    );
    await handleGesture.moveBy(const Offset(0, 32));
    await tester.pump();
    await handleGesture.up();

    await tester.pump(const Duration(milliseconds: 50));

    await tester.pumpAndSettle();

    expect(find.byType(ResidentAssistantScreen), findsOneWidget);
    expect(sheetOffset(tester), equals(0));
    expect(observer.popCount, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fast header fling dismisses the embedded sheet', (tester) async {
    final observer = TestNavigatorObserver();
    await pumpEmbeddedAssistant(
      tester,
      assistant: FakeResidentAssistantHistoryService(const []),
      observer: observer,
    );

    await tester.fling(find.text('Building OS'), const Offset(0, 320), 2200);

    await tester.pumpAndSettle();

    expect(find.byType(ResidentAssistantScreen), findsNothing);
    expect(observer.popCount, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('embedded history button still opens the conversation sheet', (
    tester,
  ) async {
    final observer = TestNavigatorObserver();
    await pumpEmbeddedAssistant(
      tester,
      assistant: FakeResidentAssistantHistoryService(const []),
      observer: observer,
    );

    await tester.tap(find.byIcon(CupertinoIcons.time_solid));
    await tester.pumpAndSettle();

    expect(find.text('Conversation history'), findsOneWidget);
    expect(observer.popCount, 0);
    expect(find.byType(ResidentAssistantScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('embedded close button dismisses the sheet once', (tester) async {
    final observer = TestNavigatorObserver();
    await pumpEmbeddedAssistant(
      tester,
      assistant: FakeResidentAssistantHistoryService(const []),
      observer: observer,
    );

    await tester.tap(find.byIcon(CupertinoIcons.xmark));
    await tester.pumpAndSettle();

    expect(find.byType(ResidentAssistantScreen), findsNothing);
    expect(observer.popCount, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'downward drag on the message list uses the same dismiss animation',
    (tester) async {
      final observer = TestNavigatorObserver();
      await pumpEmbeddedAssistant(
        tester,
        assistant: FakeResidentAssistantHistoryService(const []),
        observer: observer,
      );

      final listGesture = await tester.startGesture(
        tester.getCenter(
          find.byKey(const Key('resident_assistant_message_list')),
        ),
      );
      await listGesture.moveBy(const Offset(0, 140));
      await tester.pump();
      await listGesture.moveBy(const Offset(0, 140));
      await tester.pump();
      await listGesture.up();

      await tester.pumpAndSettle();

      expect(find.byType(ResidentAssistantScreen), findsNothing);
      expect(observer.popCount, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('message list scrolling still works without double pop', (
    tester,
  ) async {
    final observer = TestNavigatorObserver();
    final assistant = FakeResidentAssistantService(
      List<ResidentAssistantChatResponse>.generate(
        12,
        (index) => ResidentAssistantChatResponse(
          answer:
              'Assistant response #$index with enough copy to make the conversation taller.',
          sources: const [],
          provider: 'resident-workflow',
          feature: 'resident_assistant',
          sessionId: 'embedded-session',
        ),
      ),
    );

    await pumpEmbeddedAssistant(
      tester,
      assistant: assistant,
      observer: observer,
    );

    for (var i = 0; i < 12; i++) {
      await tester.enterText(find.byType(CupertinoTextField), 'Message $i');
      await tester.tap(find.byIcon(CupertinoIcons.arrow_up));
      await tester.pumpAndSettle();
    }

    final scrollable = tester.state<ScrollableState>(
      find.byType(Scrollable).first,
    );
    final beforeOffset = scrollable.position.pixels;

    await tester.drag(
      find.byKey(const Key('resident_assistant_message_list')),
      const Offset(0, 420),
    );
    await tester.pumpAndSettle();

    final afterOffset = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .pixels;
    expect(afterOffset, lessThan(beforeOffset));
    expect(find.byType(ResidentAssistantScreen), findsOneWidget);
    expect(observer.popCount, 0);
    expect(tester.takeException(), isNull);
  });
}
