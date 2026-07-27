import 'dart:async';
import 'dart:math';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:dio/dio.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';

import '../../../design_system/design_system.dart';
import '../../../widgets/loading_indicator.dart';
import '../../../routes/route_paths.dart';
import '../services/resident_assistant_cache.dart';
import '../services/resident_assistant_service.dart';
import '../utils/resident_assistant_visibility.dart';
import '../widgets/assistant_sources.dart';
import '../widgets/assistant_text.dart';
import '../../../services/ai_actions_service.dart';

const _messageStateSending = 'sending';
const _messageStateThinking = 'thinking';
const _messageStateStreaming = 'streaming';
const _messageStateComplete = 'complete';
const _messageStateFailed = 'failed';
const _messageStateCancelled = 'cancelled';
const _attachmentStatusUploading = 'uploading';
const _attachmentStatusReady = 'ready';
const _attachmentStatusFailed = 'failed';

enum ResidentAssistantVoiceState {
  idle,
  listening,
  processing,
  ready,
  error,
  permissionDenied,
  unavailable,
}

class ResidentAssistantVoiceStatus {
  const ResidentAssistantVoiceStatus({
    required this.state,
    this.message,
    this.localeId,
  });

  final ResidentAssistantVoiceState state;
  final String? message;
  final String? localeId;
}

class ResidentAssistantVoiceTranscript {
  const ResidentAssistantVoiceTranscript({
    required this.text,
    required this.finalResult,
  });

  final String text;
  final bool finalResult;
}

class ResidentAssistantVoiceLocaleOption {
  const ResidentAssistantVoiceLocaleOption({
    required this.localeId,
    required this.name,
  });

  final String localeId;
  final String name;
}

abstract class ResidentAssistantVoiceController {
  ResidentAssistantVoiceState get state;

  bool get isListening;

  Future<void> bind({
    required void Function(ResidentAssistantVoiceStatus status) onStatus,
    required void Function(ResidentAssistantVoiceTranscript transcript)
    onTranscript,
  });

  Future<ResidentAssistantVoiceState> start();

  Future<void> stop();

  Future<void> cancel();

  Future<List<ResidentAssistantVoiceLocaleOption>> locales();

  void dispose();
}

abstract class ResidentAssistantAttachmentPicker {
  Future<XFile?> capturePhoto();

  Future<List<XFile>> pickImages();

  Future<List<XFile>> pickFiles();
}

enum _AttachmentSheetAction { camera, gallery, files }

class DefaultResidentAssistantAttachmentPicker
    implements ResidentAssistantAttachmentPicker {
  DefaultResidentAssistantAttachmentPicker({ImagePicker? imagePicker})
    : _imagePicker = imagePicker ?? ImagePicker();

  final ImagePicker _imagePicker;

  @override
  Future<XFile?> capturePhoto() async {
    return _imagePicker.pickImage(source: ImageSource.camera, imageQuality: 85);
  }

  @override
  Future<List<XFile>> pickImages() async {
    return _imagePicker.pickMultiImage(imageQuality: 85);
  }

  @override
  Future<List<XFile>> pickFiles() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'png', 'jpg', 'jpeg', 'webp', 'heic'],
    );

    if (result == null) {
      return const [];
    }

    return result.files
        .where((file) => file.path != null && file.path!.isNotEmpty)
        .map((file) => XFile(file.path!, name: file.name))
        .toList();
  }
}

class SpeechToTextResidentAssistantVoiceController
    implements ResidentAssistantVoiceController {
  SpeechToTextResidentAssistantVoiceController({SpeechToText? speech})
    : _speech = speech ?? SpeechToText();

  final SpeechToText _speech;
  ResidentAssistantVoiceState _state = ResidentAssistantVoiceState.idle;
  void Function(ResidentAssistantVoiceStatus status)? _onStatus;
  void Function(ResidentAssistantVoiceTranscript transcript)? _onTranscript;
  String? _localeId;
  List<ResidentAssistantVoiceLocaleOption> _locales = const [];
  bool _initialized = false;
  bool _permissionGranted = false;

  @override
  ResidentAssistantVoiceState get state => _state;

  @override
  bool get isListening => _speech.isListening;

  @override
  Future<void> bind({
    required void Function(ResidentAssistantVoiceStatus status) onStatus,
    required void Function(ResidentAssistantVoiceTranscript transcript)
    onTranscript,
  }) {
    _onStatus = onStatus;
    _onTranscript = onTranscript;
    return Future.value();
  }

  @override
  Future<ResidentAssistantVoiceState> start() async {
    if (_speech.isListening) {
      return _state;
    }

    if (!_initialized) {
      final initialized = await _speech.initialize(
        onError: _handleError,
        onStatus: _handleStatus,
      );
      _initialized = initialized;
      _permissionGranted = await _speech.hasPermission;
      if (!initialized) {
        final state = _permissionGranted
            ? ResidentAssistantVoiceState.unavailable
            : ResidentAssistantVoiceState.permissionDenied;
        _emitState(
          state,
          message: _permissionGranted
              ? 'Speech recognition is unavailable on this device.'
              : 'Microphone permission is required for voice input.',
        );
        return state;
      }
    }

    _locales = await _loadLocales();
    _localeId = _resolveLocaleId(_locales);

    try {
      await _speech.listen(
        onResult: _handleResult,
        listenOptions: SpeechListenOptions(
          onDevice: true,
          partialResults: true,
          listenMode: ListenMode.dictation,
          cancelOnError: true,
          pauseFor: const Duration(seconds: 2),
          listenFor: const Duration(seconds: 45),
          localeId: _localeId,
        ),
      );
    } on ListenFailedException catch (error) {
      final state = _mapErrorToState(
        error.message ?? 'Voice recognition could not start.',
        permanent: true,
      );
      _emitState(
        state,
        message: error.message ?? 'Voice recognition could not start.',
      );
      return state;
    } on SpeechToTextNotInitializedException {
      _emitState(
        ResidentAssistantVoiceState.unavailable,
        message: 'Speech recognition is unavailable right now.',
      );
      return ResidentAssistantVoiceState.unavailable;
    }

    _emitState(
      ResidentAssistantVoiceState.listening,
      message: _localeId == null
          ? 'Listening…'
          : 'Listening in ${_localeLabel(_localeId!)}',
      localeId: _localeId,
    );
    return ResidentAssistantVoiceState.listening;
  }

  @override
  Future<void> stop() async {
    await _speech.stop();
  }

  @override
  Future<void> cancel() async {
    await _speech.cancel();
  }

  @override
  Future<List<ResidentAssistantVoiceLocaleOption>> locales() async {
    if (_locales.isEmpty) {
      _locales = await _loadLocales();
    }
    return _locales;
  }

  @override
  void dispose() {
    unawaited(_speech.cancel());
  }

  Future<List<ResidentAssistantVoiceLocaleOption>> _loadLocales() async {
    final locales = await _speech.locales();
    return locales
        .map(
          (locale) => ResidentAssistantVoiceLocaleOption(
            localeId: locale.localeId,
            name: locale.name,
          ),
        )
        .toList();
  }

  String? _resolveLocaleId(List<ResidentAssistantVoiceLocaleOption> locales) {
    if (locales.isEmpty) return null;

    final deviceLocale = PlatformDispatcher.instance.locale;
    final normalizedDeviceLocale = deviceLocale.countryCode == null
        ? deviceLocale.languageCode
        : '${deviceLocale.languageCode}_${deviceLocale.countryCode}';
    final preferredLanguage = deviceLocale.languageCode.toLowerCase();

    final exactMatch = locales.where((locale) {
      return locale.localeId.toLowerCase() ==
          normalizedDeviceLocale.toLowerCase();
    }).toList();
    if (exactMatch.isNotEmpty) {
      return exactMatch.first.localeId;
    }

    final languageMatch = locales.where((locale) {
      return locale.localeId.toLowerCase().startsWith(preferredLanguage);
    }).toList();
    if (languageMatch.isNotEmpty) {
      return languageMatch.first.localeId;
    }

    final englishMatch = locales.where((locale) {
      return locale.localeId.toLowerCase().startsWith('en');
    }).toList();
    if (englishMatch.isNotEmpty) {
      return englishMatch.first.localeId;
    }

    final frenchMatch = locales.where((locale) {
      return locale.localeId.toLowerCase().startsWith('fr');
    }).toList();
    if (frenchMatch.isNotEmpty) {
      return frenchMatch.first.localeId;
    }

    return locales.first.localeId;
  }

  void _handleResult(SpeechRecognitionResult result) {
    final finalResult = result.finalResult;
    final transcript = result.recognizedWords.trim();
    if (transcript.isEmpty) {
      return;
    }
    _onTranscript?.call(
      ResidentAssistantVoiceTranscript(
        text: transcript,
        finalResult: finalResult,
      ),
    );
    _emitState(
      finalResult
          ? ResidentAssistantVoiceState.processing
          : ResidentAssistantVoiceState.listening,
      message: finalResult ? 'Processing your dictation…' : null,
      localeId: _localeId,
    );
  }

  Future<void> _handleError(SpeechRecognitionError error) async {
    _permissionGranted = !_isPermissionError(error.errorMsg);
    _emitState(
      _mapErrorToState(error.errorMsg, permanent: error.permanent),
      message: _friendlyErrorMessage(error.errorMsg),
    );
  }

  void _handleStatus(String status) {
    if (status == SpeechToText.listeningStatus) {
      _emitState(
        ResidentAssistantVoiceState.listening,
        message: _localeId == null
            ? 'Listening…'
            : 'Listening in ${_localeLabel(_localeId!)}',
        localeId: _localeId,
      );
      return;
    }

    if (status == SpeechToText.doneStatus) {
      _emitState(
        ResidentAssistantVoiceState.ready,
        message: 'Dictation ready to edit.',
        localeId: _localeId,
      );
    }
  }

  void _emitState(
    ResidentAssistantVoiceState state, {
    String? message,
    String? localeId,
  }) {
    _state = state;
    _onStatus?.call(
      ResidentAssistantVoiceStatus(
        state: state,
        message: message,
        localeId: localeId ?? _localeId,
      ),
    );
  }

  ResidentAssistantVoiceState _mapErrorToState(
    String errorMsg, {
    required bool permanent,
  }) {
    final normalized = errorMsg.toLowerCase();
    if (_isPermissionError(normalized)) {
      return ResidentAssistantVoiceState.permissionDenied;
    }
    if (normalized.contains('network')) {
      return ResidentAssistantVoiceState.unavailable;
    }
    if (normalized.contains('speech_recognizer_disabled') ||
        normalized.contains('language_not_supported') ||
        normalized.contains('language_unavailable') ||
        normalized.contains('busy') ||
        normalized.contains('audio_error') ||
        normalized.contains('microphone')) {
      return ResidentAssistantVoiceState.unavailable;
    }
    return permanent
        ? ResidentAssistantVoiceState.unavailable
        : ResidentAssistantVoiceState.error;
  }

  bool _isPermissionError(String errorMsg) {
    final normalized = errorMsg.toLowerCase();
    return normalized.contains('permission') ||
        normalized.contains('notallowed') ||
        normalized.contains('restricted') ||
        normalized.contains('denied');
  }

  String _friendlyErrorMessage(String errorMsg) {
    final normalized = errorMsg.toLowerCase();
    if (_isPermissionError(normalized)) {
      return 'Microphone permission was denied.';
    }
    if (normalized.contains('network')) {
      return 'Speech recognition is unavailable without a network connection on this device.';
    }
    if (normalized.contains('busy')) {
      return 'The speech recognizer is busy right now.';
    }
    if (normalized.contains('speech_recognizer_disabled')) {
      return 'Speech recognition is turned off on this device.';
    }
    return 'Voice input could not start.';
  }

  String _localeLabel(String localeId) {
    for (final locale in _locales) {
      if (locale.localeId == localeId) {
        if (locale.localeId.toLowerCase().startsWith('fr')) return 'French';
        if (locale.localeId.toLowerCase().startsWith('en')) return 'English';
        return locale.name;
      }
    }
    if (localeId.toLowerCase().startsWith('fr')) return 'French';
    if (localeId.toLowerCase().startsWith('en')) return 'English';
    return localeId;
  }
}

String _typingStatusFor(String text) {
  final normalized = text.toLowerCase();

  if (normalized.contains('reservation') || normalized.contains('book')) {
    return 'Looking up your reservations…';
  }
  if (normalized.contains('maintenance') || normalized.contains('request')) {
    return 'Checking your building info…';
  }
  if (normalized.contains('document') || normalized.contains('bylaw')) {
    return 'Searching building documents…';
  }
  if (normalized.contains('parking')) {
    return 'Checking parking details…';
  }

  return 'Preparing your answer…';
}

class ResidentAssistantScreen extends ConsumerStatefulWidget {
  const ResidentAssistantScreen({
    super.key,
    this.embedded = false,
    this.suggestedPrompts,
    this.showIntro = true,
    this.voiceController,
    this.attachmentPicker,
  });

  /// When true, renders the assistant in its embedded sheet presentation.
  final bool embedded;

  /// Optional override for quick prompts (e.g. staff Building OS).
  final List<String>? suggestedPrompts;

  final bool showIntro;

  final ResidentAssistantVoiceController? voiceController;
  final ResidentAssistantAttachmentPicker? attachmentPicker;

  @override
  ConsumerState<ResidentAssistantScreen> createState() =>
      _ResidentAssistantScreenState();
}

class _ResidentAssistantScreenState
    extends ConsumerState<ResidentAssistantScreen>
    with TickerProviderStateMixin {
  static const double _embeddedSheetInitialExtent = 0.84;
  static const double _embeddedSheetDismissVelocity = 900.0;
  static const double _embeddedSheetDismissProgress = 0.45;
  static const double _embeddedSheetDragTouchSlop = 8.0;
  static const double _embeddedSheetDismissExtraOffset = 24.0;

  final _controller = TextEditingController();
  final _composerFocusNode = FocusNode();
  final _messages = <_ChatMessage>[];
  final _cache = ResidentAssistantCache();
  final _historySearchController = TextEditingController();
  final ScrollController _internalMessageScrollController = ScrollController();
  late final AnimationController _embeddedSheetOffsetController;
  final GlobalKey _composerContainerKey = GlobalKey();
  double _composerHeight = 0.0;
  double _lastAutoScrollExtent = 0.0;
  bool _autoScrollScheduled = false;
  bool _shouldAutoScroll = true;
  bool _isNearBottom = true;
  bool _isAtTop = true;
  double _lastViewInsetBottom = 0.0;
  double _embeddedSheetViewportHeight = 0.0;
  double _embeddedDragStartOffset = 0.0;
  int? _embeddedListPointer;
  double? _embeddedListPointerStartY;
  VelocityTracker? _embeddedListVelocityTracker;
  bool _embeddedDragActive = false;
  bool _embeddedDismissInFlight = false;
  List<ResidentAssistantConversation> _conversations = const [];
  String? _sessionId;
  bool _sending = false;
  String? _error;
  bool _loadingConversations = false;
  ProposedAiAction? _pendingAction;
  ResidentAssistantActionDraft? _actionDraft;
  final Random _random = Random();
  Timer? _revealTimer;
  Timer? _voiceReadyTimer;
  String? _activeClientMessageId;
  String? _activeUserMessageText;
  bool _cancelActiveRequest = false;
  late final ResidentAssistantVoiceController _voiceController;
  ResidentAssistantVoiceState _voiceState = ResidentAssistantVoiceState.idle;
  String? _voiceStatusMessage;
  String? _voiceErrorMessage;
  int _voiceSessionToken = 0;
  String _voiceBaselineText = '';
  final List<_ResidentAssistantDraftAttachment> _draftAttachments = [];
  late final ResidentAssistantAttachmentPicker _attachmentPicker;

  @override
  void dispose() {
    _revealTimer?.cancel();
    _voiceReadyTimer?.cancel();
    _voiceController.dispose();
    _internalMessageScrollController.removeListener(_handleMessageScroll);
    _embeddedSheetOffsetController.dispose();
    _controller.dispose();
    _composerFocusNode.dispose();
    _historySearchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _embeddedSheetOffsetController = AnimationController.unbounded(
      vsync: this,
      value: 0.0,
    );
    _attachmentPicker =
        widget.attachmentPicker ?? DefaultResidentAssistantAttachmentPicker();
    _voiceController =
        widget.voiceController ??
        SpeechToTextResidentAssistantVoiceController();
    _voiceController.bind(
      onStatus: _handleVoiceStatus,
      onTranscript: _handleVoiceTranscript,
    );
    _controller.addListener(_handleComposerTextChanged);
    _composerFocusNode.addListener(_handleComposerFocusChanged);
    _internalMessageScrollController.addListener(_handleMessageScroll);
    _bootstrapHistory();
  }

  void _handleComposerTextChanged() {
    if (!mounted) return;
    setState(() {});
  }

  void _handleComposerFocusChanged() {
    if (!mounted) return;
    setState(() {});
    if (_composerFocusNode.hasFocus && _shouldAutoScroll) {
      _scheduleAutoScrollToBottom();
    }
  }

  Future<void> _bootstrapHistory() async {
    final cachedSessionId = await _cache.readLastSessionId();
    final cachedConversations = await _cache.readConversations();
    ResidentAssistantConversation? cachedConversation;

    if (cachedSessionId != null && cachedSessionId.isNotEmpty) {
      cachedConversation = await _cache.readConversation(cachedSessionId);
    }

    if (!mounted) return;

    setState(() {
      _conversations = cachedConversations;
      if (cachedConversation != null) {
        _restoreConversation(cachedConversation);
      }
    });

    if (cachedConversation != null) {
      _scheduleAutoScrollToBottom(initial: true);
    }

    await _refreshConversations(reportErrors: false);

    if (cachedConversation == null &&
        cachedSessionId != null &&
        cachedSessionId.isNotEmpty) {
      await _openConversationById(cachedSessionId, useCacheOnly: false);
    }
  }

  Future<void> _refreshConversations({
    String? search,
    bool reportErrors = true,
  }) async {
    if (_loadingConversations) return;
    setState(() {
      _loadingConversations = true;
      _error = null;
    });
    try {
      final service = ref.read(residentAssistantServiceProvider);
      final conversations = await service.listConversations(search: search);
      if (!mounted) return;
      setState(() {
        _conversations = conversations;
      });
      await _cache.saveConversations(conversations);
    } catch (e) {
      if (!mounted) return;
      if (reportErrors) {
        setState(() {
          _error = e.toString();
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _loadingConversations = false;
        });
      }
    }
  }

  Future<void> _openConversationById(
    String id, {
    bool useCacheOnly = false,
  }) async {
    ResidentAssistantConversation? conversation;

    if (useCacheOnly) {
      conversation = await _cache.readConversation(id);
    } else {
      try {
        final service = ref.read(residentAssistantServiceProvider);
        conversation = await service.getConversation(id);
        await _cache.saveConversation(conversation);
      } catch (_) {
        conversation = await _cache.readConversation(id);
      }
    }

    if (conversation == null || !mounted) return;
    setState(() {
      _restoreConversation(conversation!);
    });
    _scheduleAutoScrollToBottom(initial: true);
  }

  void _restoreConversation(ResidentAssistantConversation conversation) {
    _sessionId = conversation.id;
    _messages
      ..clear()
      ..addAll(conversation.messages.map(_chatMessageFromConversationMessage));
    _pendingAction = _latestProposedAction(conversation.messages);
    _actionDraft = _latestActionDraft(conversation.messages);
    _controller.clear();
    _draftAttachments.clear();
    _voiceReadyTimer?.cancel();
    _voiceState = ResidentAssistantVoiceState.idle;
    _voiceStatusMessage = null;
    _voiceErrorMessage = null;
  }

  Future<void> _saveCurrentConversation() async {
    final sessionId = _sessionId;
    if (sessionId == null || sessionId.isEmpty) return;

    final assistantMessages = _messages
        .where((m) => m.role == 'assistant')
        .toList();
    final lastAssistant = assistantMessages.isNotEmpty
        ? assistantMessages.last
        : null;
    final now = DateTime.now();
    final lastAssistantMode = assistantMessages.reversed
        .firstWhere(
          (message) => message.assistantMode != null,
          orElse: () =>
              lastAssistant ??
              _ChatMessage(
                id: 'local-${DateTime.now().microsecondsSinceEpoch}',
                role: 'assistant',
                content: '',
                createdAt: now,
              ),
        )
        .assistantMode;

    final conversation = ResidentAssistantConversation(
      id: sessionId,
      title: _conversationTitleFromMessages(),
      preview: lastAssistant?.content,
      lastMessage: lastAssistant != null
          ? _conversationMessageFromChatMessage(lastAssistant)
          : null,
      lastMessageAt: now,
      pinned: _conversations
          .firstWhere(
            (item) => item.id == sessionId,
            orElse: () => ResidentAssistantConversation(id: sessionId),
          )
          .pinned,
      archived: _conversations
          .firstWhere(
            (item) => item.id == sessionId,
            orElse: () => ResidentAssistantConversation(id: sessionId),
          )
          .archived,
      assistantMode: lastAssistantMode,
      assistantType: 'resident_assistant',
      messageCount: _messages.length,
      messages: _messages.map(_conversationMessageFromChatMessage).toList(),
      createdAt: now,
      updatedAt: now,
    );

    await _cache.saveLastSessionId(sessionId);
    await _cache.saveConversation(conversation);
  }

  Future<void> _startNewChat() async {
    await _cache.saveLastSessionId(null);
    if (!mounted) return;
    setState(() {
      _sessionId = null;
      _messages.clear();
      _pendingAction = null;
      _actionDraft = null;
      _error = null;
      _draftAttachments.clear();
      _voiceReadyTimer?.cancel();
      _voiceState = ResidentAssistantVoiceState.idle;
      _voiceStatusMessage = null;
      _voiceErrorMessage = null;
      _composerFocusNode.unfocus();
    });
  }

  Future<void> _openConversation(
    ResidentAssistantConversation conversation,
  ) async {
    setState(() {
      _restoreConversation(conversation);
    });
    _scheduleAutoScrollToBottom(initial: true);
    await _cache.saveLastSessionId(conversation.id);
    await _cache.saveConversation(conversation);
  }

  Future<void> _showHistorySheet() async {
    final service = ref.read(residentAssistantServiceProvider);
    List<ResidentAssistantConversation> conversations = List.of(_conversations);
    var loading = false;
    var query = _historySearchController.text;

    Future<void> refresh(StateSetter setSheetState, {String? search}) async {
      setSheetState(() {
        loading = true;
      });
      try {
        final loaded = await service.listConversations(search: search);
        conversations = loaded;
        _conversations = loaded;
        await _cache.saveConversations(loaded);
      } catch (_) {
        conversations = await _cache.readConversations();
      } finally {
        if (mounted) {
          setSheetState(() {
            loading = false;
          });
        }
      }
    }

    await showCupertinoModalPopup<void>(
      context: context,
      builder: (sheetContext) {
        return Align(
          alignment: Alignment.bottomCenter,
          child: StatefulBuilder(
            builder: (context, setSheetState) {
              return Container(
                height: MediaQuery.sizeOf(context).height * 0.84,
                decoration: const BoxDecoration(
                  color: Color(0xFFF4F7FF),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppSpacing.lg,
                      AppSpacing.lg,
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Conversation history',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                            ),
                            CupertinoButton(
                              padding: EdgeInsets.zero,
                              onPressed: () async {
                                await _startNewChat();
                                if (context.mounted) {
                                  Navigator.of(context).pop();
                                }
                              },
                              child: const Text('New Chat'),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        CupertinoSearchTextField(
                          controller: _historySearchController,
                          placeholder: 'Search conversations',
                          onSubmitted: (value) async {
                            query = value.trim();
                            await refresh(
                              setSheetState,
                              search: query.isEmpty ? null : query,
                            );
                          },
                          onChanged: (value) {
                            query = value;
                          },
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        if (loading)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 24),
                            child: LoadingIndicator(),
                          )
                        else
                          Expanded(
                            child: ListView.separated(
                              itemCount: conversations.length,
                              separatorBuilder: (context, index) =>
                                  const SizedBox(height: AppSpacing.xs),
                              itemBuilder: (context, index) {
                                final conversation = conversations[index];
                                return _ConversationHistoryTile(
                                  conversation: conversation,
                                  onTap: () async {
                                    await _openConversation(conversation);
                                    if (context.mounted) {
                                      Navigator.of(context).pop();
                                    }
                                  },
                                  onMore: () async {
                                    await _showConversationActions(
                                      conversation,
                                      onChanged: () async {
                                        await refresh(
                                          setSheetState,
                                          search: query.isEmpty ? null : query,
                                        );
                                      },
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _showConversationActions(
    ResidentAssistantConversation conversation, {
    required Future<void> Function() onChanged,
  }) async {
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (context) {
        return CupertinoActionSheet(
          title: Text(conversation.title ?? 'New chat'),
          message: Text(conversation.preview ?? 'Conversation'),
          actions: [
            CupertinoActionSheetAction(
              onPressed: () async {
                Navigator.of(context).pop();
                await _renameConversation(conversation);
                await onChanged();
              },
              child: const Text('Rename'),
            ),
            CupertinoActionSheetAction(
              onPressed: () async {
                Navigator.of(context).pop();
                await _togglePinned(conversation);
                await onChanged();
              },
              child: Text(conversation.pinned ? 'Unpin' : 'Pin'),
            ),
            CupertinoActionSheetAction(
              onPressed: () async {
                Navigator.of(context).pop();
                await _toggleArchived(conversation);
                await onChanged();
              },
              child: Text(conversation.archived ? 'Unarchive' : 'Archive'),
            ),
            CupertinoActionSheetAction(
              isDestructiveAction: true,
              onPressed: () async {
                Navigator.of(context).pop();
                await _deleteConversation(conversation);
                await onChanged();
              },
              child: const Text('Delete'),
            ),
          ],
          cancelButton: CupertinoActionSheetAction(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
        );
      },
    );
  }

  Future<void> _renameConversation(
    ResidentAssistantConversation conversation,
  ) async {
    final controller = TextEditingController(text: conversation.title ?? '');
    final newTitle = await showCupertinoDialog<String>(
      context: context,
      builder: (dialogContext) {
        return CupertinoAlertDialog(
          title: const Text('Rename conversation'),
          content: Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: CupertinoTextField(
              controller: controller,
              placeholder: 'Conversation title',
              autofocus: true,
            ),
          ),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            CupertinoDialogAction(
              onPressed: () {
                Navigator.of(dialogContext).pop(controller.text.trim());
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
    controller.dispose();

    if (newTitle == null) return;
    final service = ref.read(residentAssistantServiceProvider);
    final updated = await service.updateConversation(
      conversation.id,
      title: newTitle,
    );
    await _cache.saveConversation(updated);
    if (!mounted) return;
    setState(() {
      _conversations = _conversations
          .map((item) => item.id == updated.id ? updated : item)
          .toList();
      if (_sessionId == updated.id) {
        _restoreConversation(updated);
      }
    });
  }

  Future<void> _togglePinned(ResidentAssistantConversation conversation) async {
    final service = ref.read(residentAssistantServiceProvider);
    final updated = await service.updateConversation(
      conversation.id,
      pinned: !conversation.pinned,
    );
    await _cache.saveConversation(updated);
    if (!mounted) return;
    setState(() {
      _conversations = _conversations
          .map((item) => item.id == updated.id ? updated : item)
          .toList();
    });
  }

  Future<void> _toggleArchived(
    ResidentAssistantConversation conversation,
  ) async {
    final service = ref.read(residentAssistantServiceProvider);
    final updated = await service.updateConversation(
      conversation.id,
      archived: !conversation.archived,
    );
    await _cache.saveConversation(updated);
    if (!mounted) return;
    setState(() {
      _conversations = _conversations
          .map((item) => item.id == updated.id ? updated : item)
          .toList();
    });
  }

  Future<void> _deleteConversation(
    ResidentAssistantConversation conversation,
  ) async {
    final service = ref.read(residentAssistantServiceProvider);
    await service.deleteConversation(conversation.id);
    await _cache.clearConversation(conversation.id);
    if (!mounted) return;
    setState(() {
      _conversations = _conversations
          .where((item) => item.id != conversation.id)
          .toList();
      if (_sessionId == conversation.id) {
        _sessionId = null;
        _messages.clear();
        _pendingAction = null;
        _actionDraft = null;
      }
    });
  }

  ResidentAssistantConversationMessage _conversationMessageFromChatMessage(
    _ChatMessage message,
  ) {
    return ResidentAssistantConversationMessage(
      id: message.id,
      role: message.role,
      content: message.content,
      assistantMode: message.assistantMode,
      provider: message.provider,
      feature: message.feature,
      actionDraft: message.actionDraft,
      proposedAction: message.proposedAction,
      sources: message.sources,
      documents: message.documents,
      attachments: message.attachments,
      attachmentIds: message.attachments
          .map((attachment) => attachment['document_id']?.toString())
          .whereType<String>()
          .toList(),
      visionSummary: message.visionSummary,
      ocrText: message.ocrText,
      vision: message.vision,
      visionMetadata: message.visionMetadata,
      createdAt: message.createdAt,
      clientMessageId: message.clientMessageId,
    );
  }

  _ChatMessage _chatMessageFromConversationMessage(
    ResidentAssistantConversationMessage message,
  ) {
    return _ChatMessage(
      id: message.id,
      role: message.role,
      content: message.content,
      sources: message.sources,
      documents: message.documents,
      assistantMode: message.assistantMode,
      provider: message.provider,
      feature: message.feature,
      actionDraft: message.actionDraft,
      proposedAction: message.proposedAction,
      createdAt: message.createdAt,
      status: _messageStateComplete,
      clientMessageId: message.clientMessageId,
      attachments: message.attachments,
      requestAttachments: message.attachments,
      visionSummary: message.visionSummary,
      ocrText: message.ocrText,
      vision: message.vision,
      visionMetadata: message.visionMetadata,
    );
  }

  ResidentAssistantActionDraft? _latestActionDraft(
    List<ResidentAssistantConversationMessage> messages,
  ) {
    final assistant = messages.where((m) => m.role == 'assistant').toList();
    for (final message in assistant.reversed) {
      if (message.actionDraft != null) {
        return message.actionDraft;
      }
    }
    return null;
  }

  ProposedAiAction? _latestProposedAction(
    List<ResidentAssistantConversationMessage> messages,
  ) {
    final assistant = messages.where((m) => m.role == 'assistant').toList();
    for (final message in assistant.reversed) {
      if (message.proposedAction != null) {
        return message.proposedAction;
      }
    }
    return null;
  }

  String? _conversationTitleFromMessages() {
    if (_messages.isEmpty) return null;
    final firstUser = _messages.firstWhere(
      (message) => message.role == 'user',
      orElse: () => _messages.first,
    );
    final title = firstUser.content.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (title.isEmpty) {
      return 'New chat';
    }
    return title.length > 50 ? title.substring(0, 50) : title;
  }

  Future<void> _moderateAction(String action) async {
    final pending = _pendingAction;
    if (pending == null) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final service = ref.read(aiActionsServiceProvider);
      final result = action == 'approve'
          ? await service.approve(pending.id)
          : await service.reject(pending.id);
      final actionRecord = result.action;
      setState(() {
        _pendingAction = null;
        _actionDraft = null;
        _messages.add(
          _ChatMessage(
            id: 'local-${DateTime.now().microsecondsSinceEpoch}',
            role: 'assistant',
            content: action == 'approve'
                ? _executionMessage(actionRecord)
                : 'Action rejected.',
            createdAt: DateTime.now(),
          ),
        );
      });
      await _saveCurrentConversation();
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      setState(() => _sending = false);
    }
  }

  String _newClientMessageId() {
    return 'msg-${DateTime.now().microsecondsSinceEpoch}-${_random.nextInt(1 << 32)}';
  }

  int _findMessageIndexByClientId(String clientMessageId, {String? role}) {
    return _messages.lastIndexWhere(
      (message) =>
          message.clientMessageId == clientMessageId &&
          (role == null || message.role == role),
    );
  }

  void _updateMessage(
    String clientMessageId,
    _ChatMessage Function(_ChatMessage message) mutate, {
    String? role,
  }) {
    final index = _findMessageIndexByClientId(clientMessageId, role: role);
    if (index < 0 || !mounted) return;

    setState(() {
      _messages[index] = mutate(_messages[index]);
    });

    if (_shouldAutoScroll && index == _messages.length - 1) {
      _scheduleAutoScrollToBottom();
    }
  }

  void _startProgressiveReveal(
    String clientMessageId,
    ResidentAssistantChatResponse response,
  ) {
    _revealTimer?.cancel();

    // Keep whitespace as reveal tokens. `String.split` discards regex
    // separators, which previously glued every revealed word together.
    final tokens = RegExp(
      r'\s+|[^\s]+',
    ).allMatches(response.answer).map((match) => match.group(0)!).toList();
    if (tokens.isEmpty) {
      _updateMessage(
        clientMessageId,
        (message) => message.copyWith(
          content: response.answer,
          status: _messageStateComplete,
          assistantMode: response.assistantMode,
          provider: response.provider,
          feature: response.feature,
          actionDraft: response.actionDraft,
          proposedAction: response.proposedAction,
          sources: widget.embedded
              ? response.sources
              : filterResidentAssistantSources(response.sources),
          documents: response.documents,
          attachments: response.attachments,
          visionSummary: response.visionSummary,
          ocrText: response.ocrText,
          vision: response.vision,
          visionMetadata: response.visionMetadata,
          requestId: response.requestId,
          processingStatus: response.processingStatus,
          latencyMs: response.latencyMs,
          persistedMessageIds: response.persistedMessageIds,
          canRetry: response.canRetry,
          canCancel: response.canCancel,
        ),
        role: 'assistant',
      );
      if (mounted) {
        setState(() => _sending = false);
      }
      _saveCurrentConversation();
      return;
    }

    var cursor = 0;
    final total = tokens.length;

    _revealTimer = Timer.periodic(const Duration(milliseconds: 28), (timer) {
      if (!mounted ||
          _cancelActiveRequest ||
          _activeClientMessageId != clientMessageId) {
        timer.cancel();
        return;
      }

      cursor = min(cursor + 2, total);
      final revealed = tokens.take(cursor).join();
      final isComplete = cursor >= total;

      _updateMessage(
        clientMessageId,
        (message) => message.copyWith(
          content: revealed,
          status: isComplete ? _messageStateComplete : _messageStateStreaming,
          assistantMode: response.assistantMode,
          provider: response.provider,
          feature: response.feature,
          actionDraft: response.actionDraft,
          proposedAction: response.proposedAction,
          sources: widget.embedded
              ? response.sources
              : filterResidentAssistantSources(response.sources),
          documents: response.documents,
          attachments: response.attachments,
          visionSummary: response.visionSummary,
          ocrText: response.ocrText,
          vision: response.vision,
          visionMetadata: response.visionMetadata,
          requestId: response.requestId,
          processingStatus: response.processingStatus,
          latencyMs: response.latencyMs,
          persistedMessageIds: response.persistedMessageIds,
          canRetry: response.canRetry,
          canCancel: response.canCancel,
        ),
        role: 'assistant',
      );

      if (isComplete) {
        timer.cancel();
        _revealTimer = null;
        if (mounted) {
          setState(() => _sending = false);
        }
        _saveCurrentConversation();
      }
    });
  }

  void _beginAssistantTurn(
    String clientMessageId,
    String userText, {
    List<_ResidentAssistantDraftAttachment> attachments = const [],
  }) {
    setState(() {
      _messages.add(
        _ChatMessage(
          id: 'user-$clientMessageId',
          role: 'user',
          content: userText,
          createdAt: DateTime.now(),
          clientMessageId: clientMessageId,
          status: _messageStateComplete,
          attachments: attachments
              .map((attachment) => attachment.toMessageJson())
              .toList(),
          requestAttachments: attachments
              .map((attachment) => attachment.toRequestJson())
              .toList(),
        ),
      );
      _messages.add(
        _ChatMessage(
          id: 'assistant-$clientMessageId',
          role: 'assistant',
          content: '',
          createdAt: DateTime.now(),
          clientMessageId: clientMessageId,
          requestText: userText,
          requestAttachments: attachments
              .map((attachment) => attachment.toRequestJson())
              .toList(),
          status: _messageStateThinking,
          canRetry: false,
          canCancel: true,
        ),
      );
      _sending = true;
      _error = null;
      _activeClientMessageId = clientMessageId;
      _activeUserMessageText = userText;
      _cancelActiveRequest = false;
      _draftAttachments.clear();
    });
    setState(() {
      _shouldAutoScroll = true;
    });
    _scheduleAutoScrollToBottom();
    _controller.clear();
  }

  void _markAssistantMessageFailed(String clientMessageId, Object error) {
    _revealTimer?.cancel();
    _revealTimer = null;
    _updateMessage(
      clientMessageId,
      (message) => message.copyWith(
        status: _messageStateFailed,
        errorText: error.toString(),
        canRetry: true,
        canCancel: false,
      ),
      role: 'assistant',
    );
  }

  void _markAssistantMessageCancelled(String clientMessageId) {
    _revealTimer?.cancel();
    _revealTimer = null;
    _updateMessage(
      clientMessageId,
      (message) => message.copyWith(
        status: _messageStateCancelled,
        canRetry: true,
        canCancel: false,
      ),
      role: 'assistant',
    );
  }

  Future<void> _retryMessage(_ChatMessage message) async {
    final clientMessageId = message.clientMessageId;
    final prompt = message.requestText ?? _activeUserMessageText ?? '';
    if (clientMessageId == null || prompt.isEmpty) return;

    final attachments = message.requestAttachments
        .map(_ResidentAssistantDraftAttachment.fromRequestJson)
        .toList();
    await _send(
      prompt,
      clientMessageId: clientMessageId,
      isRetry: true,
      attachments: attachments,
    );
  }

  Future<void> _cancelCurrentRequest() async {
    final clientMessageId = _activeClientMessageId;
    if (clientMessageId == null) return;

    setState(() {
      _cancelActiveRequest = true;
      _sending = false;
    });
    _markAssistantMessageCancelled(clientMessageId);
  }

  String _voiceStatusText() {
    return switch (_voiceState) {
      ResidentAssistantVoiceState.idle => '',
      ResidentAssistantVoiceState.listening =>
        _voiceStatusMessage ?? 'Listening…',
      ResidentAssistantVoiceState.processing =>
        _voiceStatusMessage ?? 'Processing your dictation…',
      ResidentAssistantVoiceState.ready =>
        _voiceStatusMessage ?? 'Dictation ready to edit.',
      ResidentAssistantVoiceState.error =>
        _voiceErrorMessage ?? 'Voice input could not start.',
      ResidentAssistantVoiceState.permissionDenied =>
        _voiceErrorMessage ?? 'Microphone permission is required.',
      ResidentAssistantVoiceState.unavailable =>
        _voiceErrorMessage ?? 'Voice input is unavailable on this device.',
    };
  }

  Color _voiceAccentColor() {
    return switch (_voiceState) {
      ResidentAssistantVoiceState.listening => const Color(0xFF2E6BFF),
      ResidentAssistantVoiceState.processing => const Color(0xFF1D4ED8),
      ResidentAssistantVoiceState.ready => const Color(0xFF16A34A),
      ResidentAssistantVoiceState.permissionDenied => const Color(0xFFB91C1C),
      ResidentAssistantVoiceState.error => const Color(0xFFB45309),
      ResidentAssistantVoiceState.unavailable => const Color(0xFF64748B),
      ResidentAssistantVoiceState.idle => const Color(0xFF2E6BFF),
    };
  }

  Future<void> _handleVoiceTap() async {
    if (_sending) return;

    if (_voiceController.isListening ||
        _voiceState == ResidentAssistantVoiceState.listening) {
      await _voiceController.stop();
      setState(() {
        _voiceState = ResidentAssistantVoiceState.processing;
        _voiceStatusMessage = 'Wrapping up dictation…';
      });
      _voiceReadyTimer?.cancel();
      _voiceReadyTimer = Timer(const Duration(milliseconds: 250), () {
        if (!mounted || _voiceController.isListening) return;
        setState(() {
          _voiceState = ResidentAssistantVoiceState.ready;
          _voiceStatusMessage = 'Dictation ready to edit.';
        });
      });
      return;
    }

    _voiceReadyTimer?.cancel();
    final sessionToken = ++_voiceSessionToken;
    _voiceBaselineText = _controller.text;
    setState(() {
      _voiceState = ResidentAssistantVoiceState.processing;
      _voiceErrorMessage = null;
      _voiceStatusMessage = 'Requesting speech recognition…';
    });

    final state = await _voiceController.start();
    if (!mounted || sessionToken != _voiceSessionToken) return;

    if (state == ResidentAssistantVoiceState.listening) {
      setState(() {
        _voiceState = ResidentAssistantVoiceState.listening;
        _voiceStatusMessage = _voiceStatusMessage ?? 'Listening…';
      });
      return;
    }

    if (state == ResidentAssistantVoiceState.permissionDenied ||
        state == ResidentAssistantVoiceState.unavailable ||
        state == ResidentAssistantVoiceState.error) {
      setState(() {
        _voiceState = state;
      });
    }
  }

  void _handleVoiceStatus(ResidentAssistantVoiceStatus status) {
    if (!mounted) return;

    setState(() {
      _voiceState = status.state;
      _voiceStatusMessage = status.message;
      if (status.state == ResidentAssistantVoiceState.listening) {
        _voiceErrorMessage = null;
      }
      if (status.state == ResidentAssistantVoiceState.permissionDenied ||
          status.state == ResidentAssistantVoiceState.unavailable ||
          status.state == ResidentAssistantVoiceState.error) {
        _voiceErrorMessage = status.message;
      }
    });

    if (status.state == ResidentAssistantVoiceState.ready) {
      _voiceReadyTimer?.cancel();
    }
  }

  ScrollController get _activeMessageScrollController =>
      _internalMessageScrollController;

  double get _embeddedSheetOffset => _embeddedSheetOffsetController.value;

  double get _embeddedSheetHeight =>
      _embeddedSheetViewportHeight * _embeddedSheetInitialExtent;

  double get _embeddedSheetDismissDistance =>
      (_embeddedSheetViewportHeight *
              (1.0 - _embeddedSheetInitialExtent) *
              _embeddedSheetDismissProgress)
          .clamp(40.0, double.infinity);

  void _setEmbeddedSheetOffset(double value) {
    final clamped = value.clamp(0.0, double.infinity);
    if (_embeddedSheetOffsetController.value == clamped) return;
    _embeddedSheetOffsetController.value = clamped;
  }

  void _beginEmbeddedDrag() {
    if (!widget.embedded || _embeddedDismissInFlight) return;
    _composerFocusNode.unfocus();
    _embeddedSheetOffsetController.stop();
    _embeddedDragStartOffset = _embeddedSheetOffset;
  }

  void _handleEmbeddedHeaderDragStart() {
    _beginEmbeddedDrag();
  }

  void _handleEmbeddedHeaderDragUpdate(DragUpdateDetails details) {
    if (!widget.embedded || _embeddedDismissInFlight) return;
    _setEmbeddedSheetOffset(_embeddedSheetOffset + details.primaryDelta!);
  }

  void _updateEmbeddedDrag(double delta) {
    if (!widget.embedded || _embeddedDismissInFlight) return;
    _setEmbeddedSheetOffset(_embeddedDragStartOffset + delta);
  }

  void _handleEmbeddedHeaderDragEnd(
    BuildContext context,
    DragEndDetails details,
  ) {
    _finishEmbeddedDrag(context, velocity: details.primaryVelocity ?? 0.0);
  }

  Future<void> _finishEmbeddedDrag(
    BuildContext context, {
    required double velocity,
  }) async {
    if (!widget.embedded || _embeddedDismissInFlight) return;
    final navigator = Navigator.maybeOf(context);

    final currentOffset = _embeddedSheetOffset;
    final shouldDismiss =
        currentOffset >= _embeddedSheetDismissDistance ||
        velocity >= _embeddedSheetDismissVelocity;

    if (shouldDismiss) {
      _embeddedDismissInFlight = true;
      final targetOffset =
          (_embeddedSheetViewportHeight + _embeddedSheetDismissExtraOffset)
              .clamp(currentOffset, double.infinity);
      final remainingDistance = (targetOffset - currentOffset).clamp(
        0.0,
        double.infinity,
      );
      final dismissDuration = Duration(
        milliseconds: remainingDistance <= 0
            ? 1
            : (180 + (remainingDistance / 6)).round().clamp(180, 280),
      );
      await _embeddedSheetOffsetController.animateTo(
        targetOffset,
        duration: dismissDuration,
        curve: Curves.easeOutCubic,
      );
      if (!mounted) return;
      if (_embeddedDismissInFlight && navigator != null && navigator.canPop()) {
        _composerFocusNode.unfocus();
        navigator.pop();
      }
      return;
    }

    await _embeddedSheetOffsetController.animateWith(
      SpringSimulation(
        const SpringDescription(mass: 1, stiffness: 380, damping: 32),
        currentOffset,
        0,
        velocity,
      ),
    );
  }

  void _setEmbeddedDragActive(bool value) {
    if (_embeddedDragActive == value) return;
    setState(() {
      _embeddedDragActive = value;
    });
  }

  void _handleEmbeddedListPointerDown(PointerDownEvent event) {
    if (!widget.embedded || _embeddedDismissInFlight) return;
    _embeddedListPointer = event.pointer;
    _embeddedListPointerStartY = event.position.dy;
    _embeddedListVelocityTracker = VelocityTracker.withKind(event.kind)
      ..addPosition(event.timeStamp, event.position);
  }

  void _handleEmbeddedListPointerMove(PointerMoveEvent event) {
    if (!widget.embedded || _embeddedDismissInFlight) return;
    if (_embeddedListPointer != event.pointer) return;
    _embeddedListVelocityTracker?.addPosition(event.timeStamp, event.position);
    final startY = _embeddedListPointerStartY;
    if (startY == null) return;
    final totalDelta = event.position.dy - startY;

    if (!_embeddedDragActive) {
      if (!_isAtTop || totalDelta <= _embeddedSheetDragTouchSlop) return;
      _beginEmbeddedDrag();
      _setEmbeddedDragActive(true);
    }

    _updateEmbeddedDrag(totalDelta);
  }

  void _handleEmbeddedListPointerUp(
    BuildContext context,
    PointerUpEvent event,
  ) {
    if (_embeddedListPointer != event.pointer) return;
    _embeddedListVelocityTracker?.addPosition(event.timeStamp, event.position);
    final velocity =
        _embeddedListVelocityTracker?.getVelocity().pixelsPerSecond.dy ?? 0.0;
    _clearEmbeddedListPointerState();
    if (!_embeddedDragActive) return;
    _setEmbeddedDragActive(false);
    _finishEmbeddedDrag(context, velocity: velocity);
  }

  void _handleEmbeddedListPointerCancel(PointerCancelEvent event) {
    if (_embeddedListPointer != event.pointer) return;
    _clearEmbeddedListPointerState();
    if (_embeddedDragActive) {
      _setEmbeddedDragActive(false);
      _embeddedSheetOffsetController.animateWith(
        SpringSimulation(
          const SpringDescription(mass: 1, stiffness: 380, damping: 32),
          _embeddedSheetOffset,
          0,
          0,
        ),
      );
    }
  }

  void _clearEmbeddedListPointerState() {
    _embeddedListPointer = null;
    _embeddedListPointerStartY = null;
    _embeddedListVelocityTracker = null;
  }

  void _handleMessageScroll() {
    final controller = _activeMessageScrollController;
    if (!controller.hasClients) return;

    final maxScroll = controller.position.maxScrollExtent;
    final currentScroll = controller.offset.clamp(0.0, maxScroll);
    final isAtBottom = maxScroll - currentScroll <= 96.0;
    final isAtTop = controller.offset <= 2.0;

    if (isAtTop != _isAtTop) {
      setState(() {
        _isAtTop = isAtTop;
      });
    }

    if (isAtBottom != _isNearBottom) {
      setState(() {
        _isNearBottom = isAtBottom;
      });
    }
    if (isAtBottom && !_shouldAutoScroll) {
      setState(() {
        _shouldAutoScroll = true;
      });
    }
    if (!isAtBottom && _shouldAutoScroll) {
      setState(() {
        _shouldAutoScroll = false;
      });
    }
  }

  void _updateComposerHeight() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final context = _composerContainerKey.currentContext;
      if (context == null) return;
      final renderBox = context.findRenderObject();
      if (renderBox is! RenderBox || !renderBox.hasSize) return;
      final newHeight = renderBox.size.height;
      if (newHeight != _composerHeight) {
        setState(() {
          _composerHeight = newHeight;
        });
        if (_shouldAutoScroll) {
          _scheduleAutoScrollToBottom();
        }
      }
    });
  }

  void _scheduleAutoScrollToBottom({bool initial = false}) {
    if (!initial && !_shouldAutoScroll) return;
    if (_autoScrollScheduled) return;
    if (initial) {
      _shouldAutoScroll = true;
    }
    _autoScrollScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _autoScrollScheduled = false;
      if (!mounted || (!_shouldAutoScroll && !initial)) return;
      final controller = _activeMessageScrollController;
      if (!controller.hasClients) return;
      _updateComposerHeight();

      final target = controller.position.maxScrollExtent;
      final currentOffset = controller.offset.clamp(0.0, target);
      if (initial || (target - currentOffset).abs() > 1) {
        if (initial) {
          controller.jumpTo(target);
        } else {
          controller.animateTo(
            target,
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOut,
          );
        }
        _lastAutoScrollExtent = target;
      }

      if (initial) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || (!_shouldAutoScroll && !initial)) return;
          if (!controller.hasClients) return;
          final nextTarget = controller.position.maxScrollExtent;
          if (nextTarget != _lastAutoScrollExtent) {
            controller.jumpTo(nextTarget);
            _lastAutoScrollExtent = nextTarget;
          }
        });
      }
    });
  }

  void _handleVoiceTranscript(ResidentAssistantVoiceTranscript transcript) {
    if (!mounted) return;

    final voiceText = transcript.text.trim();
    if (voiceText.isEmpty) return;

    final combined = _voiceBaselineText.trim().isEmpty
        ? voiceText
        : '${_voiceBaselineText.trimRight()} $voiceText'.trim();

    _controller.value = TextEditingValue(
      text: combined,
      selection: TextSelection.collapsed(offset: combined.length),
    );

    setState(() {
      _voiceState = transcript.finalResult
          ? ResidentAssistantVoiceState.processing
          : ResidentAssistantVoiceState.listening;
      _voiceStatusMessage = transcript.finalResult
          ? 'Processing your dictation…'
          : 'Listening…';
    });

    if (transcript.finalResult) {
      _voiceReadyTimer?.cancel();
      _voiceReadyTimer = Timer(const Duration(milliseconds: 220), () {
        if (!mounted) return;
        setState(() {
          _voiceState = ResidentAssistantVoiceState.ready;
          _voiceStatusMessage = 'Dictation ready to edit.';
        });
      });
    }
  }

  bool get _hasPendingAttachmentUploads => _draftAttachments.any(
    (attachment) => attachment.status == _attachmentStatusUploading,
  );

  bool get _hasAttachmentFailures => _draftAttachments.any(
    (attachment) => attachment.status == _attachmentStatusFailed,
  );

  Future<void> _handleAttachmentTap() async {
    if (_sending) return;

    final action = await showCupertinoModalPopup<_AttachmentSheetAction>(
      context: context,
      useRootNavigator: true,
      builder: (context) {
        return CupertinoActionSheet(
          title: const Text('Attach'),
          actions: [
            CupertinoActionSheetAction(
              onPressed: () =>
                  Navigator.of(context).pop(_AttachmentSheetAction.camera),
              child: const Text('Camera'),
            ),
            CupertinoActionSheetAction(
              onPressed: () =>
                  Navigator.of(context).pop(_AttachmentSheetAction.gallery),
              child: const Text('Gallery'),
            ),
            CupertinoActionSheetAction(
              onPressed: () =>
                  Navigator.of(context).pop(_AttachmentSheetAction.files),
              child: const Text('Files'),
            ),
          ],
          cancelButton: CupertinoActionSheetAction(
            onPressed: () => Navigator.of(context).pop(null),
            child: const Text('Cancel'),
          ),
        );
      },
    );

    if (action == null) return;

    if (action == _AttachmentSheetAction.camera) {
      final file = await _attachmentPicker.capturePhoto();
      if (file != null) {
        await _enqueueAttachment(file);
      }
      return;
    }

    if (action == _AttachmentSheetAction.gallery) {
      final files = await _attachmentPicker.pickImages();
      for (final file in files) {
        await _enqueueAttachment(file);
      }
      return;
    }

    if (action == _AttachmentSheetAction.files) {
      final files = await _attachmentPicker.pickFiles();
      for (final file in files) {
        await _enqueueAttachment(file);
      }
    }
  }

  void _handleComposerSubmitted(String value) {
    if (_sending) return;
    _composerFocusNode.unfocus();
    _send(
      value,
      attachments: List<_ResidentAssistantDraftAttachment>.from(
        _draftAttachments,
      ),
    );
  }

  void _insertComposerPrompt(String prompt) {
    final current = _controller.text.trim();
    final next = current.isEmpty ? prompt : '$current $prompt';
    _controller.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
  }

  List<_ComposerSuggestion> _composerSuggestions() {
    final contextKey = _composerContextKey();
    switch (contextKey) {
      case _ComposerContextKey.maintenance:
        return const [
          _ComposerSuggestion(
            label: 'Add Photo',
            prompt: 'I would like to add a photo to my maintenance request.',
          ),
          _ComposerSuggestion(
            label: 'Cancel Request',
            prompt: 'I would like to cancel my maintenance request.',
          ),
          _ComposerSuggestion(
            label: 'Request Update',
            prompt: 'Can I get an update on my maintenance request?',
          ),
          _ComposerSuggestion(
            label: 'New Request',
            prompt: 'I need to report a maintenance issue.',
          ),
        ];
      case _ComposerContextKey.reservation:
        return const [
          _ComposerSuggestion(
            label: 'Change Reservation',
            prompt: 'I would like to change my reservation.',
          ),
          _ComposerSuggestion(
            label: 'Cancel Reservation',
            prompt: 'I would like to cancel my reservation.',
          ),
          _ComposerSuggestion(
            label: 'Reserve Again',
            prompt: 'I would like to make another reservation.',
          ),
          _ComposerSuggestion(
            label: 'Guest Suite',
            prompt: 'I would like to reserve a guest suite.',
          ),
        ];
      case _ComposerContextKey.visitorParking:
        return const [
          _ComposerSuggestion(
            label: 'Extend Pass',
            prompt: 'I need to extend my visitor parking pass.',
          ),
          _ComposerSuggestion(
            label: 'Cancel Pass',
            prompt: 'I need to cancel my visitor parking pass.',
          ),
          _ComposerSuggestion(
            label: 'Create Another Pass',
            prompt: 'I need to create another visitor parking pass.',
          ),
        ];
      case _ComposerContextKey.payment:
        return const [
          _ComposerSuggestion(
            label: 'Outstanding Balance',
            prompt: 'What is my outstanding balance?',
          ),
          _ComposerSuggestion(
            label: 'Download Receipt',
            prompt: 'I would like to download a receipt.',
          ),
          _ComposerSuggestion(
            label: 'Recent Payments',
            prompt: 'Show me my recent payments.',
          ),
        ];
      case _ComposerContextKey.documents:
        return const [
          _ComposerSuggestion(
            label: 'Documents',
            prompt: 'Help me find a building document.',
          ),
          _ComposerSuggestion(
            label: 'Announcements',
            prompt: 'Show me the latest announcements.',
          ),
          _ComposerSuggestion(
            label: 'Building Rules',
            prompt: 'Show me the building rules.',
          ),
        ];
      case _ComposerContextKey.general:
        return const [
          _ComposerSuggestion(
            label: 'Reserve Amenity',
            prompt: 'I would like to reserve an amenity.',
          ),
          _ComposerSuggestion(
            label: 'Guest Suite',
            prompt: 'I would like to reserve a guest suite.',
          ),
          _ComposerSuggestion(
            label: 'Visitor Parking',
            prompt: 'I need a visitor parking pass.',
          ),
          _ComposerSuggestion(
            label: 'Maintenance',
            prompt: 'I need to report a maintenance issue.',
          ),
          _ComposerSuggestion(
            label: 'Documents',
            prompt: 'Help me find a building document.',
          ),
          _ComposerSuggestion(
            label: 'Packages',
            prompt: 'Do I have any packages?',
          ),
          _ComposerSuggestion(
            label: 'Payments',
            prompt: 'I have a question about my payments.',
          ),
          _ComposerSuggestion(
            label: 'Move Booking',
            prompt: 'I would like to change my reservation.',
          ),
          _ComposerSuggestion(label: 'Lost & Found', prompt: 'I lost an item.'),
          _ComposerSuggestion(
            label: 'Message Management',
            prompt: 'I would like to send a message to management.',
          ),
          _ComposerSuggestion(
            label: 'Request Key',
            prompt: 'I need to request a key or fob.',
          ),
          _ComposerSuggestion(
            label: 'Book Elevator',
            prompt: 'I would like to book the elevator.',
          ),
          _ComposerSuggestion(
            label: 'Announcements',
            prompt: 'Show me the latest announcements.',
          ),
          _ComposerSuggestion(
            label: 'Building Rules',
            prompt: 'Show me the building rules.',
          ),
          _ComposerSuggestion(
            label: 'Emergency Contacts',
            prompt: 'Show me emergency contacts.',
          ),
        ];
    }
  }

  _ComposerContextKey _composerContextKey() {
    final snapshot = <String>[
      _activeUserMessageText ?? '',
      _actionDraft?.summary ?? '',
      _pendingAction?.summary ?? '',
      if (_messages.isNotEmpty) _messages.last.content,
      if (_messages.isNotEmpty) _messages.last.requestText ?? '',
    ].join(' ').toLowerCase();

    if (snapshot.contains('maintenance') ||
        snapshot.contains('repair') ||
        snapshot.contains('leak') ||
        snapshot.contains('issue')) {
      return _ComposerContextKey.maintenance;
    }
    if (snapshot.contains('reservation') ||
        snapshot.contains('amenity') ||
        snapshot.contains('book') ||
        snapshot.contains('guest suite')) {
      return _ComposerContextKey.reservation;
    }
    if (snapshot.contains('visitor parking') ||
        snapshot.contains('parking pass') ||
        snapshot.contains('parking')) {
      return _ComposerContextKey.visitorParking;
    }
    if (snapshot.contains('payment') ||
        snapshot.contains('invoice') ||
        snapshot.contains('balance') ||
        snapshot.contains('receipt') ||
        snapshot.contains('fee')) {
      return _ComposerContextKey.payment;
    }
    if (snapshot.contains('document') ||
        snapshot.contains('notice') ||
        snapshot.contains('rule') ||
        snapshot.contains('announcement')) {
      return _ComposerContextKey.documents;
    }

    return _ComposerContextKey.general;
  }

  bool get _showInlineSuggestions =>
      _messages.isEmpty &&
      _composerFocusNode.hasFocus &&
      !_sending &&
      _controller.text.trim().isEmpty;

  Future<void> _enqueueAttachment(XFile file) async {
    final attachment = _ResidentAssistantDraftAttachment.fromXFile(file);
    setState(() {
      _draftAttachments.add(attachment);
    });
    await _uploadAttachment(attachment.id);
  }

  Future<void> _uploadAttachment(String attachmentId) async {
    final index = _draftAttachments.indexWhere(
      (item) => item.id == attachmentId,
    );
    if (index < 0) return;

    final attachment = _draftAttachments[index];
    final cancelToken = CancelToken();
    _updateAttachment(
      attachmentId,
      attachment.copyWith(
        status: _attachmentStatusUploading,
        progress: 0,
        errorText: null,
        cancelToken: cancelToken,
      ),
    );

    try {
      final service = ref.read(residentAssistantAttachmentServiceProvider);
      final uploaded = await service.uploadXFile(
        XFile(attachment.localPath, name: attachment.name),
        onSendProgress: (sent, total) {
          if (!mounted) return;
          final progress = total <= 0 ? 0.0 : sent / total;
          _updateAttachment(
            attachmentId,
            attachment.copyWith(
              status: _attachmentStatusUploading,
              progress: progress,
              cancelToken: cancelToken,
            ),
          );
        },
        cancelToken: cancelToken,
      );

      _updateAttachment(
        attachmentId,
        attachment.copyWith(
          status: _attachmentStatusReady,
          progress: 1,
          documentId: uploaded.id,
          downloadUrl: uploaded.downloadUrl,
          metadata: uploaded.metadata,
          cancelToken: null,
        ),
      );
    } on DioException catch (error) {
      if (CancelToken.isCancel(error)) {
        _removeAttachment(attachmentId);
        return;
      }
      _updateAttachment(
        attachmentId,
        attachment.copyWith(
          status: _attachmentStatusFailed,
          errorText: error.message ?? error.toString(),
          cancelToken: null,
        ),
      );
    } catch (error) {
      _updateAttachment(
        attachmentId,
        attachment.copyWith(
          status: _attachmentStatusFailed,
          errorText: error.toString(),
          cancelToken: null,
        ),
      );
    }
  }

  void _updateAttachment(
    String attachmentId,
    _ResidentAssistantDraftAttachment next,
  ) {
    final index = _draftAttachments.indexWhere(
      (item) => item.id == attachmentId,
    );
    if (index < 0 || !mounted) return;
    setState(() {
      _draftAttachments[index] = next;
    });
  }

  void _removeAttachment(String attachmentId) {
    final index = _draftAttachments.indexWhere(
      (item) => item.id == attachmentId,
    );
    if (index < 0 || !mounted) return;
    final attachment = _draftAttachments[index];
    attachment.cancelToken?.cancel('removed');
    setState(() {
      _draftAttachments.removeAt(index);
    });
  }

  Future<void> _retryAttachment(String attachmentId) async {
    await _uploadAttachment(attachmentId);
  }

  void _moveAttachment(int oldIndex, int newIndex) {
    if (newIndex < 0 || newIndex >= _draftAttachments.length) return;
    setState(() {
      final item = _draftAttachments.removeAt(oldIndex);
      _draftAttachments.insert(newIndex, item);
    });
  }

  Future<void> _send(
    String text, {
    String? clientMessageId,
    bool isRetry = false,
    List<_ResidentAssistantDraftAttachment> attachments = const [],
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty ||
        _sending ||
        _hasPendingAttachmentUploads ||
        _hasAttachmentFailures) {
      return;
    }

    final requestClientMessageId = clientMessageId ?? _newClientMessageId();
    if (!isRetry) {
      _beginAssistantTurn(
        requestClientMessageId,
        trimmed,
        attachments: attachments,
      );
    } else {
      _revealTimer?.cancel();
      _revealTimer = null;
      setState(() {
        _sending = true;
        _error = null;
        _activeClientMessageId = requestClientMessageId;
        _activeUserMessageText = trimmed;
        _cancelActiveRequest = false;
        final index = _findMessageIndexByClientId(
          requestClientMessageId,
          role: 'assistant',
        );
        if (index >= 0) {
          _messages[index] = _messages[index].copyWith(
            content: '',
            status: _messageStateThinking,
            errorText: null,
            canRetry: false,
            canCancel: true,
            requestAttachments: attachments
                .map((attachment) => attachment.toRequestJson())
                .toList(),
          );
        } else {
          _messages.add(
            _ChatMessage(
              id: 'assistant-$requestClientMessageId',
              role: 'assistant',
              content: '',
              createdAt: DateTime.now(),
              clientMessageId: requestClientMessageId,
              requestText: trimmed,
              status: _messageStateThinking,
              canRetry: false,
              canCancel: true,
              requestAttachments: attachments
                  .map((attachment) => attachment.toRequestJson())
                  .toList(),
            ),
          );
        }
      });
    }

    try {
      final service = ref.read(residentAssistantServiceProvider);
      final response = await service.chat(
        trimmed,
        sessionId: _sessionId,
        clientMessageId: requestClientMessageId,
        attachments: attachments
            .map((attachment) => attachment.toRequestJson())
            .toList(),
      );
      if (_cancelActiveRequest ||
          _activeClientMessageId != requestClientMessageId) {
        return;
      }
      if (response.sessionId != null) {
        _sessionId = response.sessionId;
      }
      setState(() {
        _pendingAction = response.proposedAction;
        _actionDraft = response.actionDraft;
      });
      _startProgressiveReveal(requestClientMessageId, response);
    } catch (e) {
      if (_cancelActiveRequest &&
          _activeClientMessageId == requestClientMessageId) {
        return;
      }
      _markAssistantMessageFailed(requestClientMessageId, e);
      setState(() => _error = e.toString());
      if (mounted) {
        setState(() => _sending = false);
      }
    }
    _composerFocusNode.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.embedded) {
      return SafeArea(
        top: false,
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            _embeddedSheetViewportHeight = constraints.maxHeight;
            return AnimatedBuilder(
              animation: _embeddedSheetOffsetController,
              child: _buildAssistantSurface(context, embeddedSheet: true),
              builder: (context, child) {
                final offset = _embeddedSheetOffset.clamp(
                  0.0,
                  constraints.maxHeight + _embeddedSheetDismissExtraOffset,
                );
                final dragProgress = _embeddedSheetDismissDistance <= 0
                    ? 0.0
                    : (offset / _embeddedSheetDismissDistance).clamp(0.0, 1.0);
                return Align(
                  alignment: Alignment.bottomCenter,
                  child: Transform.translate(
                    key: const Key('building_os_sheet_transform'),
                    offset: Offset(0, offset),
                    child: SizedBox(
                      width: double.infinity,
                      height: _embeddedSheetHeight,
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(28),
                        ),
                        child: Material(
                          color: Color.fromRGBO(
                            248,
                            250,
                            255,
                            1.0 - (dragProgress * 0.05),
                          ),
                          child: child,
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      );
    }

    return CupertinoPageScaffold(
      backgroundColor: const Color(0xFFF4F7FF),
      child: SafeArea(
        top: false,
        bottom: false,
        child: _buildAssistantSurface(context),
      ),
    );
  }

  Widget _buildAssistantSurface(
    BuildContext context, {
    bool embeddedSheet = false,
  }) {
    final mediaQuery = MediaQuery.of(context);
    final topInset = embeddedSheet ? 8.0 : mediaQuery.padding.top + 8.0;
    final bottomViewInset = mediaQuery.viewInsets.bottom;
    final bottomSafeArea = mediaQuery.padding.bottom;
    final bottomComposerPadding = bottomViewInset + bottomSafeArea + 14;
    final showInlineSuggestions = _showInlineSuggestions;
    final hasMessages = _messages.isNotEmpty;
    final measuredComposerArea = _composerHeight > 0 ? _composerHeight : 0.0;
    final fallbackBottomPadding =
        bottomComposerPadding + (showInlineSuggestions ? 244 : 168);
    final messageListBottomPadding = measuredComposerArea > 0
        ? measuredComposerArea + 16
        : fallbackBottomPadding;

    if (bottomViewInset != _lastViewInsetBottom) {
      _lastViewInsetBottom = bottomViewInset;
      if (_shouldAutoScroll) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _scheduleAutoScrollToBottom();
        });
      }
    }

    _updateComposerHeight();

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () {
        if (_composerFocusNode.hasFocus) {
          _composerFocusNode.unfocus();
        }
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          const _AssistantBackground(),
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: _AssistantTopBar(
                  embedded: embeddedSheet,
                  topInset: topInset,
                  onVerticalDragStart: embeddedSheet
                      ? _handleEmbeddedHeaderDragStart
                      : null,
                  onVerticalDragUpdate: embeddedSheet
                      ? _handleEmbeddedHeaderDragUpdate
                      : null,
                  onVerticalDragEnd: embeddedSheet
                      ? (details) =>
                            _handleEmbeddedHeaderDragEnd(context, details)
                      : null,
                  onClose: () {
                    if (_composerFocusNode.hasFocus) {
                      _composerFocusNode.unfocus();
                    }
                    if (Navigator.of(context).canPop()) {
                      Navigator.of(context).pop();
                      return;
                    }

                    try {
                      GoRouter.of(context).pop();
                      return;
                    } catch (_) {}

                    GoRouter.of(context).go(RoutePaths.home);
                  },
                  onHistory: _showHistorySheet,
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (_) {
                      _handleMessageScroll();
                      return false;
                    },
                    child: Listener(
                      behavior: HitTestBehavior.translucent,
                      onPointerDown: embeddedSheet
                          ? _handleEmbeddedListPointerDown
                          : null,
                      onPointerMove: embeddedSheet
                          ? _handleEmbeddedListPointerMove
                          : null,
                      onPointerUp: embeddedSheet
                          ? (event) =>
                                _handleEmbeddedListPointerUp(context, event)
                          : null,
                      onPointerCancel: embeddedSheet
                          ? _handleEmbeddedListPointerCancel
                          : null,
                      child: hasMessages
                          ? ListView.builder(
                              key: const Key('resident_assistant_message_list'),
                              controller: _internalMessageScrollController,
                              physics: embeddedSheet && _embeddedDragActive
                                  ? const NeverScrollableScrollPhysics()
                                  : const BouncingScrollPhysics(
                                      parent: AlwaysScrollableScrollPhysics(),
                                    ),
                              padding: EdgeInsets.only(
                                top: 0,
                                bottom: messageListBottomPadding,
                              ),
                              itemCount: _messages.length,
                              itemBuilder: (context, index) {
                                final message = _messages[index];
                                final previous = index > 0
                                    ? _messages[index - 1]
                                    : null;
                                final next = index + 1 < _messages.length
                                    ? _messages[index + 1]
                                    : null;
                                final sameAsPrevious =
                                    previous?.role == message.role;
                                final sameAsNext = next?.role == message.role;
                                final groupPosition =
                                    !sameAsPrevious && !sameAsNext
                                    ? _BubbleGroupPosition.single
                                    : !sameAsPrevious
                                    ? _BubbleGroupPosition.first
                                    : !sameAsNext
                                    ? _BubbleGroupPosition.last
                                    : _BubbleGroupPosition.middle;

                                return Padding(
                                  key: ValueKey(
                                    'resident_assistant_message_$index',
                                  ),
                                  padding: EdgeInsets.only(
                                    bottom: sameAsNext ? 3 : 16,
                                  ),
                                  child: _ConversationCard(
                                    message: message,
                                    groupPosition: groupPosition,
                                    sources: message.role == 'assistant'
                                        ? message.sources
                                        : const [],
                                    documents: message.role == 'assistant'
                                        ? message.documents
                                        : const [],
                                    onRetry:
                                        message.role == 'assistant' &&
                                            (message.status ==
                                                    _messageStateFailed ||
                                                message.status ==
                                                    _messageStateCancelled)
                                        ? () => _retryMessage(message)
                                        : null,
                                    onCancel:
                                        message.role == 'assistant' &&
                                            _activeClientMessageId ==
                                                message.clientMessageId &&
                                            (message.status ==
                                                    _messageStateSending ||
                                                message.status ==
                                                    _messageStateThinking ||
                                                message.status ==
                                                    _messageStateStreaming)
                                        ? _cancelCurrentRequest
                                        : null,
                                  ),
                                );
                              },
                            )
                          : ListView(
                              key: const Key('resident_assistant_message_list'),
                              controller: _internalMessageScrollController,
                              physics: embeddedSheet && _embeddedDragActive
                                  ? const NeverScrollableScrollPhysics()
                                  : const BouncingScrollPhysics(
                                      parent: AlwaysScrollableScrollPhysics(),
                                    ),
                              padding: EdgeInsets.only(
                                top: 0,
                                bottom: messageListBottomPadding,
                              ),
                              children: [
                                const SizedBox(height: 16),
                                _EntranceFadeSlide(
                                  duration: const Duration(milliseconds: 220),
                                  offsetY: 10,
                                  child: const _EmptyAssistantState(
                                    title: 'How can I help?',
                                    subtitle:
                                        'Ask anything about your building.',
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ),
              KeyedSubtree(
                key: const Key('resident_assistant_composer_container'),
                child: Padding(
                  key: _composerContainerKey,
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    bottomComposerPadding,
                  ),
                  child: _EntranceFadeSlide(
                    duration: const Duration(milliseconds: 260),
                    offsetY: 8,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _InlineSuggestionRail(
                          visible: showInlineSuggestions,
                          suggestions: _composerSuggestions(),
                          onSuggestionTap: (suggestion) {
                            _insertComposerPrompt(suggestion.prompt);
                          },
                        ),
                        if (showInlineSuggestions) const SizedBox(height: 10),
                        _ComposerBar(
                          key: const Key('resident_assistant_composer'),
                          controller: _controller,
                          focusNode: _composerFocusNode,
                          attachments: _draftAttachments,
                          isSending: _sending,
                          onSend: () =>
                              _handleComposerSubmitted(_controller.text),
                          onAttachTap: _handleAttachmentTap,
                          onVoiceTap: _handleVoiceTap,
                          voiceState: _voiceState,
                          voiceStatusText: _voiceStatusText(),
                          accentColor: _voiceAccentColor(),
                          onAttachmentRemove: _removeAttachment,
                          onAttachmentRetry: _retryAttachment,
                          onAttachmentMoveUp: _moveAttachment,
                          onAttachmentMoveDown: _moveAttachment,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (_pendingAction != null &&
              _pendingAction!.status == 'awaiting_approval')
            Positioned(
              left: AppSpacing.lg,
              right: AppSpacing.lg,
              bottom: bottomComposerPadding + 104,
              child: _ApprovalCard(
                pendingAction: _pendingAction!,
                onApprove: _sending ? null : () => _moderateAction('approve'),
                onReject: _sending ? null : () => _moderateAction('reject'),
              ),
            ),
          if (_pendingAction == null && _actionDraft != null)
            Positioned(
              left: AppSpacing.lg,
              right: AppSpacing.lg,
              bottom: bottomComposerPadding + 104,
              child: _SummaryCard(
                draft: _actionDraft!,
                onConfirm: _sending ? null : () => _send('Confirm'),
                onEdit: _sending ? null : () => _send('Edit'),
                onCancel: _sending ? null : () => _send('Cancel'),
              ),
            ),
          if (_sending)
            Positioned(
              left: AppSpacing.lg,
              right: AppSpacing.lg,
              bottom: bottomComposerPadding + 88,
              child: const _SendingOrb(),
            ),
          if (_error != null)
            Positioned(
              left: AppSpacing.lg,
              right: AppSpacing.lg,
              bottom: bottomComposerPadding + 164,
              child: _ErrorToast(message: _error!),
            ),
          if (!_isNearBottom)
            Positioned(
              right: AppSpacing.lg,
              bottom: bottomComposerPadding + 166,
              child: CupertinoButton(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                color: CupertinoColors.white,
                borderRadius: BorderRadius.circular(999),
                onPressed: () {
                  setState(() {
                    _shouldAutoScroll = true;
                  });
                  _scheduleAutoScrollToBottom();
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      CupertinoIcons.arrow_up_circle_fill,
                      size: 16,
                      color: Color(0xFF0F172A),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Latest',
                      style: AppTypography.caption.copyWith(
                        color: const Color(0xFF0F172A),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({
    required this.onPressed,
    this.size = 40,
    this.iconSize = 18,
  });

  final VoidCallback onPressed;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: Size(size, size),
      onPressed: onPressed,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: CupertinoColors.white.withValues(alpha: 0.72),
          shape: BoxShape.circle,
          boxShadow: const [
            BoxShadow(
              color: Color(0x1F0F172A),
              blurRadius: 14,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Icon(
          CupertinoIcons.xmark,
          size: iconSize,
          color: const Color(0xFF0F172A),
        ),
      ),
    );
  }
}

class _ChatMessage {
  _ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    this.sources = const [],
    this.documents = const [],
    this.attachments = const [],
    this.requestAttachments = const [],
    this.assistantMode,
    this.provider,
    this.feature,
    this.actionDraft,
    this.proposedAction,
    this.visionSummary,
    this.ocrText,
    this.vision = const {},
    this.visionMetadata = const [],
    this.createdAt,
    this.status = _messageStateComplete,
    this.errorText,
    this.clientMessageId,
    this.requestText,
    this.requestId,
    this.processingStatus,
    this.canRetry = false,
    this.canCancel = false,
    this.latencyMs,
    this.persistedMessageIds = const [],
  });

  final String id;
  final String role;
  final String content;
  final List<Map<String, dynamic>> sources;
  final List<Map<String, dynamic>> documents;
  final List<Map<String, dynamic>> attachments;
  final List<Map<String, dynamic>> requestAttachments;
  final String? assistantMode;
  final String? provider;
  final String? feature;
  final ResidentAssistantActionDraft? actionDraft;
  final ProposedAiAction? proposedAction;
  final String? visionSummary;
  final String? ocrText;
  final Map<String, dynamic> vision;
  final List<Map<String, dynamic>> visionMetadata;
  final DateTime? createdAt;
  final String status;
  final String? errorText;
  final String? clientMessageId;
  final String? requestText;
  final String? requestId;
  final String? processingStatus;
  final bool canRetry;
  final bool canCancel;
  final int? latencyMs;
  final List<String> persistedMessageIds;

  _ChatMessage copyWith({
    String? id,
    String? role,
    String? content,
    List<Map<String, dynamic>>? sources,
    List<Map<String, dynamic>>? documents,
    List<Map<String, dynamic>>? attachments,
    List<Map<String, dynamic>>? requestAttachments,
    String? assistantMode,
    String? provider,
    String? feature,
    ResidentAssistantActionDraft? actionDraft,
    ProposedAiAction? proposedAction,
    String? visionSummary,
    String? ocrText,
    Map<String, dynamic>? vision,
    List<Map<String, dynamic>>? visionMetadata,
    DateTime? createdAt,
    String? status,
    String? errorText,
    String? clientMessageId,
    String? requestText,
    String? requestId,
    String? processingStatus,
    bool? canRetry,
    bool? canCancel,
    int? latencyMs,
    List<String>? persistedMessageIds,
  }) {
    return _ChatMessage(
      id: id ?? this.id,
      role: role ?? this.role,
      content: content ?? this.content,
      sources: sources ?? this.sources,
      documents: documents ?? this.documents,
      attachments: attachments ?? this.attachments,
      requestAttachments: requestAttachments ?? this.requestAttachments,
      assistantMode: assistantMode ?? this.assistantMode,
      provider: provider ?? this.provider,
      feature: feature ?? this.feature,
      actionDraft: actionDraft ?? this.actionDraft,
      proposedAction: proposedAction ?? this.proposedAction,
      visionSummary: visionSummary ?? this.visionSummary,
      ocrText: ocrText ?? this.ocrText,
      vision: vision ?? this.vision,
      visionMetadata: visionMetadata ?? this.visionMetadata,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      errorText: errorText ?? this.errorText,
      clientMessageId: clientMessageId ?? this.clientMessageId,
      requestText: requestText ?? this.requestText,
      requestId: requestId ?? this.requestId,
      processingStatus: processingStatus ?? this.processingStatus,
      canRetry: canRetry ?? this.canRetry,
      canCancel: canCancel ?? this.canCancel,
      latencyMs: latencyMs ?? this.latencyMs,
      persistedMessageIds: persistedMessageIds ?? this.persistedMessageIds,
    );
  }
}

class _ResidentAssistantDraftAttachment {
  _ResidentAssistantDraftAttachment({
    required this.id,
    required this.name,
    required this.localPath,
    required this.mimeType,
    this.documentId,
    this.downloadUrl,
    this.metadata = const {},
    this.status = _attachmentStatusReady,
    this.progress = 0,
    this.errorText,
    this.cancelToken,
  });

  factory _ResidentAssistantDraftAttachment.fromXFile(XFile file) {
    return _ResidentAssistantDraftAttachment(
      id: 'attachment-${DateTime.now().microsecondsSinceEpoch}-${file.name.hashCode}',
      name: file.name,
      localPath: file.path,
      mimeType: _mimeTypeForPath(file.path),
      status: _attachmentStatusUploading,
    );
  }

  factory _ResidentAssistantDraftAttachment.fromRequestJson(
    Map<String, dynamic> json,
  ) {
    return _ResidentAssistantDraftAttachment(
      id:
          json['document_id']?.toString() ??
          'attachment-${DateTime.now().microsecondsSinceEpoch}',
      name: json['original_name']?.toString() ?? 'Attachment',
      localPath: json['download_url']?.toString() ?? '',
      mimeType: json['mime_type']?.toString() ?? 'application/octet-stream',
      documentId: json['document_id']?.toString(),
      downloadUrl: json['download_url']?.toString(),
      metadata: json['metadata'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(json['metadata'] as Map)
          : const {},
      status: _attachmentStatusReady,
      progress: 1,
    );
  }

  final String id;
  final String name;
  final String localPath;
  final String mimeType;
  final String? documentId;
  final String? downloadUrl;
  final Map<String, dynamic> metadata;
  final String status;
  final double progress;
  final String? errorText;
  final CancelToken? cancelToken;

  bool get isImage => mimeType.startsWith('image/');

  _ResidentAssistantDraftAttachment copyWith({
    String? id,
    String? name,
    String? localPath,
    String? mimeType,
    String? documentId,
    String? downloadUrl,
    Map<String, dynamic>? metadata,
    String? status,
    double? progress,
    String? errorText,
    CancelToken? cancelToken,
  }) {
    return _ResidentAssistantDraftAttachment(
      id: id ?? this.id,
      name: name ?? this.name,
      localPath: localPath ?? this.localPath,
      mimeType: mimeType ?? this.mimeType,
      documentId: documentId ?? this.documentId,
      downloadUrl: downloadUrl ?? this.downloadUrl,
      metadata: metadata ?? this.metadata,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      errorText: errorText ?? this.errorText,
      cancelToken: cancelToken ?? this.cancelToken,
    );
  }

  Map<String, dynamic> toRequestJson() {
    return {
      'document_id': documentId,
      'file_name': name,
      'mime_type': mimeType,
      if (downloadUrl != null) 'download_url': downloadUrl,
      if (metadata.isNotEmpty) 'metadata': metadata,
    };
  }

  Map<String, dynamic> toMessageJson() {
    return {
      'document_id': documentId,
      'original_name': name,
      'mime_type': mimeType,
      'download_url': downloadUrl,
      'metadata': metadata,
      'status': status,
      'progress': progress,
      if (errorText != null) 'error_text': errorText,
    };
  }
}

class _ConversationHistoryTile extends StatelessWidget {
  const _ConversationHistoryTile({
    required this.conversation,
    required this.onTap,
    required this.onMore,
  });

  final ResidentAssistantConversation conversation;
  final VoidCallback onTap;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: CupertinoColors.white.withValues(alpha: 0.86),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0x1A0F172A)),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: conversation.pinned
                      ? [const Color(0xFF2563EB), const Color(0xFF7C3AED)]
                      : [const Color(0xFF0F172A), const Color(0xFF334155)],
                ),
              ),
              child: const Icon(
                CupertinoIcons.chat_bubble_text_fill,
                color: CupertinoColors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          conversation.title ?? 'New chat',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ),
                      if (conversation.pinned)
                        const Padding(
                          padding: EdgeInsets.only(left: 6),
                          child: Icon(
                            CupertinoIcons.pin_fill,
                            size: 14,
                            color: Color(0xFF2563EB),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    conversation.preview ?? 'New chat',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF475569),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: onMore,
              child: const Icon(
                CupertinoIcons.ellipsis_circle,
                color: Color(0xFF475569),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _executionMessage(AiActionRecord action) {
  if (action.status == 'failed') {
    return 'Action failed: ${action.failureReason ?? 'execution error.'}';
  }

  final entityType = action.result?['entity_type']?.toString();

  if (entityType == 'amenity_reservation') {
    return 'Reservation created successfully.';
  }
  if (entityType == 'visitor_parking_pass') {
    return 'Visitor parking pass created successfully.';
  }
  if (entityType == 'maintenance_request') {
    return 'Maintenance request created successfully.';
  }
  if (entityType == 'service_conversation') {
    return 'Message sent to management successfully.';
  }
  if (entityType == 'lost_found_item') {
    return 'Lost or found item report created successfully.';
  }

  return 'Action approved and executed (${action.status}).';
}

String _requestLabel(String requestType) {
  return switch (requestType) {
    'access' => 'Access request',
    'lost_item' => 'Lost item',
    'found_item' => 'Found item',
    'general' => 'General request',
    _ => requestType.replaceAll('_', ' ').toUpperCase(),
  };
}

String _operationLabel(String operationType) {
  return switch (operationType) {
    'reservation_lookup' => 'My reservations',
    'reservation_cancel' => 'Cancel reservation',
    'reservation_reschedule' => 'Move reservation',
    'visitor_lookup' => 'Visitor parking',
    'visitor_cancel' => 'Cancel pass',
    'visitor_extend' => 'Extend pass',
    'guest_lookup' => 'Guest suite',
    'guest_cancel' => 'Cancel guest suite',
    'guest_reschedule' => 'Change guest suite',
    'maintenance_lookup' => 'Maintenance',
    'maintenance_cancel' => 'Cancel maintenance',
    'conversation_lookup' => 'Messages',
    'conversation_reply' => 'Reply',
    'conversation_archive' => 'Archive',
    'resident_assets' => 'Resident assets',
    _ => operationType.replaceAll('_', ' ').toUpperCase(),
  };
}

String _selectedItemLabel(Map<String, dynamic> item) {
  final title = item['title']?.toString() ?? 'Selected item';
  final subtitle = item['subtitle']?.toString();
  final status = item['status']?.toString();

  return [
    title,
    if (subtitle != null && subtitle.isNotEmpty) subtitle,
    if (status != null && status.isNotEmpty) status,
  ].join(' · ');
}

IconData _attachmentIconFor(Map<String, dynamic> attachment) {
  final mimeType = attachment['mime_type']?.toString().toLowerCase() ?? '';
  final name =
      attachment['original_name']?.toString().toLowerCase() ??
      attachment['name']?.toString().toLowerCase() ??
      '';

  return _attachmentIconForName(name, mimeType);
}

IconData _attachmentIconForName(String name, String mimeType) {
  if (mimeType.startsWith('image/') ||
      name.endsWith('.png') ||
      name.endsWith('.jpg') ||
      name.endsWith('.jpeg') ||
      name.endsWith('.webp') ||
      name.endsWith('.heic')) {
    return CupertinoIcons.photo;
  }
  if (mimeType.contains('pdf') || name.endsWith('.pdf')) {
    return CupertinoIcons.doc_text_fill;
  }
  if (name.endsWith('.qr') || name.contains('qr')) {
    return CupertinoIcons.qrcode;
  }
  return CupertinoIcons.doc_fill;
}

String _mimeTypeForPath(String path) {
  final lower = path.toLowerCase();
  if (lower.endsWith('.png')) return 'image/png';
  if (lower.endsWith('.webp')) return 'image/webp';
  if (lower.endsWith('.heic')) return 'image/heic';
  if (lower.endsWith('.pdf')) return 'application/pdf';
  if (lower.endsWith('.gif')) return 'image/gif';
  return 'image/jpeg';
}

class _AssistantBackground extends StatelessWidget {
  const _AssistantBackground();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFFFDFEFF),
            const Color(0xFFF8FAFF),
            const Color(0xFFF6F8FC),
          ],
        ),
      ),
      child: Stack(
        children: [
          const _GlowOrb(
            alignment: Alignment(-0.92, -0.92),
            size: 120,
            colors: [Color(0x123B82F6), Color(0x003B82F6)],
          ),
          const _GlowOrb(
            alignment: Alignment(0.92, -0.8),
            size: 100,
            colors: [Color(0x10C084FC), Color(0x00C084FC)],
          ),
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: const SizedBox.expand(),
          ),
        ],
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({
    required this.alignment,
    required this.size,
    required this.colors,
  });

  final Alignment alignment;
  final double size;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: colors),
        ),
      ),
    );
  }
}

class _AssistantTopBar extends StatelessWidget {
  const _AssistantTopBar({
    required this.onClose,
    required this.onHistory,
    this.embedded = false,
    this.topInset = 0.0,
    this.onVerticalDragStart,
    this.onVerticalDragUpdate,
    this.onVerticalDragEnd,
  });

  final VoidCallback onClose;
  final VoidCallback onHistory;
  final bool embedded;
  final double topInset;
  final VoidCallback? onVerticalDragStart;
  final ValueChanged<DragUpdateDetails>? onVerticalDragUpdate;
  final ValueChanged<DragEndDetails>? onVerticalDragEnd;

  @override
  Widget build(BuildContext context) {
    final header = LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 360;
        final controlSize = compact ? 34.0 : 38.0;
        final iconSize = compact ? 15.0 : 16.0;
        final toolbarHeight = compact ? 50.0 : 54.0;

        final toolbar = SizedBox(
          height: toolbarHeight,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Align(
                alignment: Alignment.center,
                child: Text(
                  'Building OS',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: const Color(0xFF1F2937),
                    fontWeight: FontWeight.w400,
                    letterSpacing: 0.12,
                    fontSize: compact ? 16 : 18,
                  ),
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: _CloseButton(
                  onPressed: onClose,
                  size: controlSize,
                  iconSize: iconSize,
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: CupertinoButton(
                  padding: EdgeInsets.zero,
                  minimumSize: Size(controlSize, controlSize),
                  onPressed: onHistory,
                  child: const Icon(
                    CupertinoIcons.time_solid,
                    size: 16,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
            ],
          ),
        );

        if (!embedded) {
          return SizedBox(
            height: topInset + toolbarHeight,
            child: Align(alignment: Alignment.bottomCenter, child: toolbar),
          );
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: topInset.clamp(8.0, 12.0)),
            Center(
              child: Container(
                key: const Key('building_os_drag_handle'),
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1).withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 10),
            toolbar,
            const SizedBox(height: 6),
          ],
        );
      },
    );

    if (!embedded) {
      return Container(
        key: const Key('resident_assistant_header'),
        child: header,
      );
    }

    return GestureDetector(
      key: const Key('building_os_header_drag_region'),
      behavior: HitTestBehavior.translucent,
      onVerticalDragStart: onVerticalDragStart == null
          ? null
          : (_) => onVerticalDragStart!(),
      onVerticalDragUpdate: onVerticalDragUpdate,
      onVerticalDragEnd: onVerticalDragEnd,
      child: Container(
        key: const Key('resident_assistant_header'),
        color: Colors.transparent,
        child: header,
      ),
    );
  }
}

class _InlineSuggestionRail extends StatelessWidget {
  const _InlineSuggestionRail({
    required this.visible,
    required this.suggestions,
    required this.onSuggestionTap,
  });

  final bool visible;
  final List<_ComposerSuggestion> suggestions;
  final void Function(_ComposerSuggestion) onSuggestionTap;

  @override
  Widget build(BuildContext context) {
    return visible
        ? SizedBox(
            key: const ValueKey('inline_suggestion_rail'),
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: suggestions.length,
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final suggestion = suggestions[index];
                return _InlineSuggestionChip(
                  label: suggestion.label,
                  onTap: () => onSuggestionTap(suggestion),
                );
              },
            ),
          )
        : const SizedBox.shrink(key: ValueKey('inline_suggestion_hidden'));
  }
}

enum _ComposerContextKey {
  maintenance,
  reservation,
  visitorParking,
  payment,
  documents,
  general,
}

class _ComposerSuggestion {
  const _ComposerSuggestion({required this.label, required this.prompt});

  final String label;
  final String prompt;
}

class _InlineSuggestionChip extends StatelessWidget {
  const _InlineSuggestionChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final icon = _iconForLabel(label);
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: Size.zero,
      onPressed: onTap,
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: CupertinoColors.white.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: const Color(0x140F172A)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: const Color(0xFF64748B)),
            const SizedBox(width: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.body.copyWith(
                color: const Color(0xFF0F172A),
                fontSize: 13.5,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyAssistantState extends StatelessWidget {
  const _EmptyAssistantState({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTypography.headline.copyWith(
              color: const Color(0xFF0F172A),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(
              color: const Color(0xFF475569),
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }
}

IconData _iconForLabel(String label) {
  final normalized = label.toLowerCase();
  if (normalized.contains('reserve') || normalized.contains('booking')) {
    return CupertinoIcons.calendar;
  }
  if (normalized.contains('guest')) {
    return CupertinoIcons.person_2;
  }
  if (normalized.contains('visitor') || normalized.contains('parking')) {
    return CupertinoIcons.car_detailed;
  }
  if (normalized.contains('maintenance') || normalized.contains('request')) {
    return CupertinoIcons.wrench;
  }
  if (normalized.contains('document') || normalized.contains('rule')) {
    return CupertinoIcons.doc_text;
  }
  if (normalized.contains('package')) {
    return CupertinoIcons.cube_box;
  }
  if (normalized.contains('payment') || normalized.contains('receipt')) {
    return CupertinoIcons.creditcard;
  }
  if (normalized.contains('lost') || normalized.contains('found')) {
    return CupertinoIcons.location;
  }
  if (normalized.contains('message')) {
    return CupertinoIcons.chat_bubble_text;
  }
  if (normalized.contains('key')) {
    return CupertinoIcons.lock;
  }
  if (normalized.contains('elevator')) {
    return CupertinoIcons.arrow_up_arrow_down;
  }
  if (normalized.contains('announcement')) {
    return CupertinoIcons.bell;
  }
  if (normalized.contains('emergency')) {
    return CupertinoIcons.phone;
  }
  return CupertinoIcons.sparkles;
}

class _EntranceFadeSlide extends StatelessWidget {
  const _EntranceFadeSlide({
    required this.child,
    required this.duration,
    this.offsetY = 8,
  });

  final Widget child;
  final Duration duration;
  final double offsetY;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        final eased = Curves.easeOutCubic.transform(value);
        return Opacity(
          opacity: eased,
          child: Transform.translate(
            offset: Offset(0, (1 - eased) * offsetY),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

enum _BubbleGroupPosition { single, first, middle, last }

class _ConversationCard extends StatelessWidget {
  const _ConversationCard({
    required this.message,
    required this.groupPosition,
    required this.sources,
    required this.documents,
    this.onRetry,
    this.onCancel,
  });

  final _ChatMessage message;
  final _BubbleGroupPosition groupPosition;
  final List<Map<String, dynamic>> sources;
  final List<Map<String, dynamic>> documents;
  final VoidCallback? onRetry;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == 'user';
    final isBusy =
        message.status == _messageStateSending ||
        message.status == _messageStateThinking ||
        message.status == _messageStateStreaming;
    final statusText = switch (message.status) {
      _messageStateSending => 'Sending…',
      _messageStateThinking => _typingStatusFor(
        message.requestText ?? message.content,
      ),
      _messageStateStreaming => 'Preparing your answer…',
      _messageStateFailed => 'Failed to send',
      _messageStateCancelled => 'Cancelled',
      _messageStateComplete => '',
      _ => '',
    };
    final screenWidth = MediaQuery.sizeOf(context).width;
    final assistantMaxWidth = min(
      screenWidth * 0.78,
      screenWidth - (AppSpacing.lg * 2) - 33,
    );

    final bubble = ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: isUser ? screenWidth * 0.72 : assistantMaxWidth,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isUser
              ? const Color(0xFF172033).withValues(alpha: 0.98)
              : CupertinoColors.white.withValues(alpha: 0.96),
          borderRadius: _bubbleBorderRadius(isUser),
          boxShadow: isUser
              ? null
              : const [
                  BoxShadow(
                    color: Color(0x100F172A),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (message.content.isNotEmpty)
              Text(
                normalizeAssistantText(message.content),
                style: AppTypography.body.copyWith(
                  color: isUser
                      ? CupertinoColors.white
                      : const Color(0xFF111827),
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                ),
              ),
            if (message.attachments.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: message.attachments.take(4).map((attachment) {
                  return _MiniChip(
                    label:
                        attachment['original_name']?.toString() ??
                        attachment['name']?.toString() ??
                        'Attachment',
                    icon: _attachmentIconFor(attachment),
                  );
                }).toList(),
              ),
            ],
            if (!isUser &&
                (message.visionSummary != null || message.ocrText != null)) ...[
              const SizedBox(height: 12),
              if (message.visionSummary != null)
                Text(
                  'Analysis: ${message.visionSummary}',
                  style: AppTypography.caption.copyWith(
                    color: const Color(0xFF475569),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              if (message.ocrText != null) ...[
                const SizedBox(height: 6),
                Text(
                  'OCR: ${message.ocrText}',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: const Color(0xFF64748B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
            if (!isUser && isBusy) ...[
              const SizedBox(height: 10),
              const _TypingDots(),
              const SizedBox(height: 8),
              Text(
                statusText,
                style: AppTypography.caption.copyWith(
                  color: const Color(0xFF64748B),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (!isUser && message.status == _messageStateFailed) ...[
              const SizedBox(height: 12),
              Text(
                message.errorText ?? 'Try sending the message again.',
                style: AppTypography.caption.copyWith(
                  color: const Color(0xFFB91C1C),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (!isUser &&
                (message.status == _messageStateFailed ||
                    message.status == _messageStateCancelled)) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  if (onRetry != null)
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: onRetry,
                      child: const Text('Retry'),
                    ),
                  if (onCancel != null) ...[
                    const SizedBox(width: 8),
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: onCancel,
                      child: const Text('Cancel'),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );

    final messageColumn = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: isUser
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        bubble,
        if (!isUser && (sources.isNotEmpty || documents.isNotEmpty))
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 3),
            child: AssistantSourcesFooter(
              sources: sources,
              documents: documents,
            ),
          ),
      ],
    );

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser &&
              (groupPosition == _BubbleGroupPosition.first ||
                  groupPosition == _BubbleGroupPosition.single)) ...[
            const _HomaAvatar(),
            const SizedBox(width: 7),
          ],
          messageColumn,
        ],
      ),
    );
  }

  BorderRadius _bubbleBorderRadius(bool isUser) {
    final isSingle = groupPosition == _BubbleGroupPosition.single;
    final isFirst = groupPosition == _BubbleGroupPosition.first;
    final isLast = groupPosition == _BubbleGroupPosition.last;
    final top = const Radius.circular(19);
    final connected = const Radius.circular(6);
    final bottom = const Radius.circular(19);

    if (isSingle) return BorderRadius.all(top);
    if (isUser) {
      return BorderRadius.only(
        topLeft: top,
        topRight: isFirst ? top : connected,
        bottomLeft: bottom,
        bottomRight: isLast ? bottom : connected,
      );
    }
    return BorderRadius.only(
      topLeft: isFirst ? top : connected,
      topRight: top,
      bottomLeft: isLast ? bottom : connected,
      bottomRight: bottom,
    );
  }
}

class _HomaAvatar extends StatelessWidget {
  const _HomaAvatar();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 26,
      height: 26,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [Color(0xFF6D5DFB), Color(0xFF3B82F6)],
        ),
      ),
      child: Text(
        'H',
        style: AppTypography.caption.copyWith(
          color: CupertinoColors.white,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _TypingDots extends StatefulWidget {
  const _TypingDots();

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (index) {
            final phase = ((_controller.value * 3) + index) % 3;
            final opacity = phase < 1
                ? 0.35
                : phase < 2
                ? 0.7
                : 1.0;
            return Padding(
              padding: EdgeInsets.only(right: index == 2 ? 0 : 5),
              child: Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: const Color(0xFF2E6BFF).withValues(alpha: opacity),
                  shape: BoxShape.circle,
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

class _MiniChip extends StatelessWidget {
  const _MiniChip({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF1FF),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: const Color(0xFF2E6BFF)),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTypography.caption.copyWith(
              color: const Color(0xFF1E293B),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _DraftAttachmentTile extends StatelessWidget {
  const _DraftAttachmentTile({
    required this.attachment,
    required this.onRemove,
    this.onRetry,
    this.onMoveUp,
    this.onMoveDown,
  });

  final _ResidentAssistantDraftAttachment attachment;
  final VoidCallback onRemove;
  final VoidCallback? onRetry;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;

  @override
  Widget build(BuildContext context) {
    final progress = attachment.status == _attachmentStatusUploading
        ? attachment.progress.clamp(0.0, 1.0)
        : attachment.status == _attachmentStatusReady
        ? 1.0
        : 0.0;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: CupertinoColors.white.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x1F0F172A)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF1FF),
              borderRadius: BorderRadius.circular(14),
            ),
            clipBehavior: Clip.antiAlias,
            child: attachment.isImage && File(attachment.localPath).existsSync()
                ? Image.file(File(attachment.localPath), fit: BoxFit.cover)
                : Icon(
                    _attachmentIconForName(
                      attachment.name,
                      attachment.mimeType,
                    ),
                    color: const Color(0xFF2E6BFF),
                    size: 20,
                  ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  attachment.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: const Color(0xFF0F172A),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  switch (attachment.status) {
                    _attachmentStatusUploading =>
                      'Uploading ${(progress * 100).toStringAsFixed(0)}%',
                    _attachmentStatusReady => 'Ready for analysis',
                    _attachmentStatusFailed =>
                      attachment.errorText ?? 'Upload failed',
                    _ => 'Attachment',
                  },
                  style: AppTypography.caption.copyWith(
                    color: const Color(0xFF64748B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    height: 4,
                    color: const Color(0xFFE2E8F0),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: progress,
                      child: Container(
                        color: attachment.status == _attachmentStatusFailed
                            ? const Color(0xFFB91C1C)
                            : const Color(0xFF2E6BFF),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (onMoveUp != null)
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(24, 24),
                  onPressed: onMoveUp,
                  child: const Icon(CupertinoIcons.arrow_up_circle, size: 20),
                ),
              if (onMoveDown != null)
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(24, 24),
                  onPressed: onMoveDown,
                  child: const Icon(CupertinoIcons.arrow_down_circle, size: 20),
                ),
              if (onRetry != null)
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(24, 24),
                  onPressed: onRetry,
                  child: const Icon(CupertinoIcons.refresh_circled, size: 20),
                ),
              CupertinoButton(
                padding: EdgeInsets.zero,
                minimumSize: const Size(24, 24),
                onPressed: onRemove,
                child: const Icon(CupertinoIcons.xmark_circle_fill, size: 20),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ApprovalCard extends StatelessWidget {
  const _ApprovalCard({
    required this.pendingAction,
    required this.onApprove,
    required this.onReject,
  });

  final ProposedAiAction pendingAction;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CupertinoColors.white.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2A0F172A),
            blurRadius: 24,
            offset: Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Action pending approval',
            style: AppTypography.label.copyWith(
              color: const Color(0xFF0F172A),
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            pendingAction.summary ?? pendingAction.actionType,
            style: AppTypography.caption.copyWith(
              color: const Color(0xFF475569),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: CupertinoButton(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  color: const Color(0xFF111827),
                  borderRadius: BorderRadius.circular(18),
                  onPressed: onApprove,
                  child: const Text('Approve'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: CupertinoButton(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(18),
                  onPressed: onReject,
                  child: const Text(
                    'Reject',
                    style: TextStyle(color: Color(0xFF0F172A)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.draft,
    required this.onConfirm,
    required this.onEdit,
    required this.onCancel,
  });

  final ResidentAssistantActionDraft draft;
  final VoidCallback? onConfirm;
  final VoidCallback? onEdit;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final hasReservationDetails =
        draft.reservationType != null ||
        draft.availability.isNotEmpty ||
        draft.alternatives.isNotEmpty ||
        draft.policyWarnings.isNotEmpty ||
        draft.fees.isNotEmpty ||
        draft.timeline.isNotEmpty ||
        draft.items.isNotEmpty ||
        draft.operationType != null;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CupertinoColors.white.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2A0F172A),
            blurRadius: 24,
            offset: Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Summary',
            style: AppTypography.label.copyWith(
              color: const Color(0xFF0F172A),
              fontWeight: FontWeight.w800,
            ),
          ),
          if (draft.reservationType != null ||
              draft.requestType != null ||
              draft.operationType != null) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (draft.reservationType != null)
                  _InlinePill(
                    label: _reservationLabel(draft.reservationType!),
                    icon: CupertinoIcons.calendar_badge_plus,
                  ),
                if (draft.requestType != null)
                  _InlinePill(
                    label: _requestLabel(draft.requestType!),
                    icon: CupertinoIcons.doc_text_fill,
                  ),
                if (draft.operationType != null)
                  _InlinePill(
                    label: _operationLabel(draft.operationType!),
                    icon: CupertinoIcons.arrow_2_circlepath,
                    backgroundColor: const Color(0xFFF8FAFC),
                    iconColor: const Color(0xFF334155),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          ...draft.summaryLines.map(
            (line) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                line,
                style: AppTypography.body.copyWith(
                  color: const Color(0xFF0F172A),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          if (draft.summaryLines.isEmpty) ...[
            Text(
              draft.summary,
              style: AppTypography.body.copyWith(
                color: const Color(0xFF0F172A),
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          if (draft.displaySlots.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: draft.displaySlots.map((slot) {
                final label = slot['label']?.toString() ?? 'Field';
                final value = slot['value']?.toString() ?? '';
                return _InlinePill(
                  label: value.isEmpty ? label : '$label: $value',
                  icon: CupertinoIcons.tag_fill,
                  backgroundColor: const Color(0xFFF8FAFC),
                  iconColor: const Color(0xFF334155),
                );
              }).toList(),
            ),
          ],
          if (draft.selectedItem != null) ...[
            const SizedBox(height: 12),
            _InlinePill(
              label: _selectedItemLabel(draft.selectedItem!),
              icon: CupertinoIcons.check_mark_circled_solid,
              backgroundColor: const Color(0xFFF0FDF4),
              iconColor: const Color(0xFF15803D),
            ),
          ],
          if (draft.items.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Items',
              style: AppTypography.caption.copyWith(
                color: const Color(0xFF334155),
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: draft.items.take(5).map((item) {
                final title = item['title']?.toString() ?? 'Item';
                final subtitle = item['subtitle']?.toString();
                final status = item['status']?.toString();
                return _InlinePill(
                  label: [
                    title,
                    if (subtitle != null && subtitle.isNotEmpty) subtitle,
                    if (status != null && status.isNotEmpty) status,
                  ].join(' · '),
                  icon: CupertinoIcons.list_bullet,
                  backgroundColor: const Color(0xFFF8FAFC),
                  iconColor: const Color(0xFF334155),
                );
              }).toList(),
            ),
          ],
          if (draft.question != null) ...[
            const SizedBox(height: 8),
            Text(
              draft.question!,
              style: AppTypography.caption.copyWith(
                color: const Color(0xFF475569),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (hasReservationDetails) ...[
            const SizedBox(height: 14),
            _ReservationDetailsBlock(draft: draft),
          ],
          if (draft.confirmationRequired) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: CupertinoButton(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    color: const Color(0xFF111827),
                    borderRadius: BorderRadius.circular(18),
                    onPressed: onConfirm,
                    child: const Text('Confirm'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: CupertinoButton(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(18),
                    onPressed: onEdit,
                    child: const Text(
                      'Edit',
                      style: TextStyle(color: Color(0xFF0F172A)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: CupertinoButton(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    color: const Color(0xFFFDE2E5),
                    borderRadius: BorderRadius.circular(18),
                    onPressed: onCancel,
                    child: const Text(
                      'Cancel',
                      style: TextStyle(color: Color(0xFF7F1D1D)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ReservationDetailsBlock extends StatelessWidget {
  const _ReservationDetailsBlock({required this.draft});

  final ResidentAssistantActionDraft draft;

  @override
  Widget build(BuildContext context) {
    final availabilityStatus = draft.availability['status']?.toString();
    final availabilityReason = draft.availability['reason']?.toString();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Reservation details',
            style: AppTypography.caption.copyWith(
              color: const Color(0xFF334155),
              fontWeight: FontWeight.w800,
            ),
          ),
          if (draft.policyWarnings.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: draft.policyWarnings
                  .map(
                    (warning) => _InlinePill(
                      label: warning,
                      icon: CupertinoIcons.exclamationmark_triangle_fill,
                      backgroundColor: const Color(0xFFFFF7ED),
                      iconColor: const Color(0xFFB45309),
                    ),
                  )
                  .toList(),
            ),
          ],
          if (availabilityStatus != null || availabilityReason != null) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (availabilityStatus != null)
                  _InlinePill(
                    label: 'Availability: ${availabilityStatus.toUpperCase()}',
                    icon: CupertinoIcons.clock_fill,
                    backgroundColor: const Color(0xFFEAF1FF),
                    iconColor: const Color(0xFF2E6BFF),
                  ),
                if (availabilityReason != null && availabilityReason.isNotEmpty)
                  _InlinePill(
                    label: availabilityReason,
                    icon: CupertinoIcons.info_circle_fill,
                    backgroundColor: const Color(0xFFF1F5F9),
                    iconColor: const Color(0xFF475569),
                  ),
              ],
            ),
          ],
          if (draft.fees.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: draft.fees.entries.map((entry) {
                return _InlinePill(
                  label: '${_formatLabel(entry.key)}: ${entry.value}',
                  icon: CupertinoIcons.money_dollar_circle_fill,
                  backgroundColor: const Color(0xFFF0FDF4),
                  iconColor: const Color(0xFF16A34A),
                );
              }).toList(),
            ),
          ],
          if (draft.timeline.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Timeline',
              style: AppTypography.caption.copyWith(
                color: const Color(0xFF334155),
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            ...draft.timeline.take(3).map((entry) {
              final label = entry['label']?.toString() ?? 'Slot';
              final value =
                  entry['value']?.toString() ??
                  entry['start']?.toString() ??
                  entry['date']?.toString() ??
                  '';
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  value.isEmpty ? label : '$label: $value',
                  style: AppTypography.caption.copyWith(
                    color: const Color(0xFF475569),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              );
            }),
          ],
          if (draft.alternatives.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Alternatives',
              style: AppTypography.caption.copyWith(
                color: const Color(0xFF334155),
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: draft.alternatives.take(4).map((entry) {
                final text = entry.values
                    .map((value) => value.toString())
                    .join(' · ');
                return _InlinePill(
                  label: text,
                  icon: CupertinoIcons.arrow_right_circle_fill,
                  backgroundColor: const Color(0xFFF8FAFC),
                  iconColor: const Color(0xFF334155),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _ComposerBar extends StatelessWidget {
  const _ComposerBar({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.attachments,
    required this.isSending,
    required this.onSend,
    required this.onAttachTap,
    required this.onVoiceTap,
    required this.voiceState,
    required this.voiceStatusText,
    required this.accentColor,
    required this.onAttachmentRemove,
    required this.onAttachmentRetry,
    required this.onAttachmentMoveUp,
    required this.onAttachmentMoveDown,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final List<_ResidentAssistantDraftAttachment> attachments;
  final bool isSending;
  final VoidCallback onSend;
  final VoidCallback onAttachTap;
  final VoidCallback onVoiceTap;
  final ResidentAssistantVoiceState voiceState;
  final String voiceStatusText;
  final Color accentColor;
  final void Function(String attachmentId) onAttachmentRemove;
  final void Function(String attachmentId) onAttachmentRetry;
  final void Function(int oldIndex, int newIndex) onAttachmentMoveUp;
  final void Function(int oldIndex, int newIndex) onAttachmentMoveDown;

  @override
  Widget build(BuildContext context) {
    final isListening = voiceState == ResidentAssistantVoiceState.listening;
    final isProcessing = voiceState == ResidentAssistantVoiceState.processing;
    final isActive = isListening || isProcessing;
    final isMuting =
        voiceState == ResidentAssistantVoiceState.permissionDenied ||
        voiceState == ResidentAssistantVoiceState.unavailable ||
        voiceState == ResidentAssistantVoiceState.error;

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 360;
        final horizontalPadding = compact ? 6.0 : 14.0;
        final verticalPadding = compact ? 8.0 : 12.0;
        final buttonSize = compact ? 30.0 : 42.0;
        final sendSize = compact ? 32.0 : 44.0;
        final spacing = compact ? 2.0 : 10.0;
        final composerTextPadding = EdgeInsetsDirectional.fromSTEB(
          compact ? 16.0 : 18.0,
          compact ? 12.0 : 14.0,
          compact ? 16.0 : 18.0,
          compact ? 12.0 : 14.0,
        );

        return ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: verticalPadding,
              ),
              decoration: BoxDecoration(
                color: CupertinoColors.white.withValues(alpha: 0.76),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: const Color(0xFFCBD5E1).withValues(alpha: 0.72),
                  width: 1,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x220F172A),
                    blurRadius: 28,
                    offset: Offset(0, 16),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (attachments.isNotEmpty) ...[
                    Column(
                      children: [
                        for (var index = 0; index < attachments.length; index++)
                          Padding(
                            padding: EdgeInsets.only(
                              bottom: index == attachments.length - 1 ? 10 : 8,
                            ),
                            child: _DraftAttachmentTile(
                              attachment: attachments[index],
                              onRemove: () =>
                                  onAttachmentRemove(attachments[index].id),
                              onRetry:
                                  attachments[index].status ==
                                      _attachmentStatusFailed
                                  ? () =>
                                        onAttachmentRetry(attachments[index].id)
                                  : null,
                              onMoveUp: index > 0
                                  ? () => onAttachmentMoveUp(index, index - 1)
                                  : null,
                              onMoveDown: index < attachments.length - 1
                                  ? () => onAttachmentMoveDown(index, index + 1)
                                  : null,
                            ),
                          ),
                      ],
                    ),
                  ],
                  SizedBox(
                    width: double.infinity,
                    child: CupertinoTextField(
                      controller: controller,
                      focusNode: focusNode,
                      placeholder: 'Ask Homa',
                      placeholderStyle: AppTypography.body.copyWith(
                        color: const Color(0xFF94A3B8),
                        fontWeight: FontWeight.w500,
                      ),
                      cursorColor: const Color(0xFF2E6BFF),
                      maxLines: compact ? 2 : 4,
                      minLines: 1,
                      style: AppTypography.body.copyWith(
                        color: const Color(0xFF0F172A),
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: null,
                      padding: composerTextPadding,
                      onSubmitted: (_) => isSending ? null : onSend(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _ComposerIconButton(
                        icon: CupertinoIcons.add,
                        onPressed: onAttachTap,
                        accentColor: const Color(0xFF0F766E),
                        size: buttonSize,
                        iconSize: compact ? 16 : 18,
                      ),
                      const Spacer(),
                      _ComposerIconButton(
                        icon: isListening
                            ? CupertinoIcons.stop_fill
                            : CupertinoIcons.mic_fill,
                        onPressed: onVoiceTap,
                        active: isActive,
                        accentColor: isMuting
                            ? const Color(0xFF64748B)
                            : accentColor,
                        size: buttonSize,
                        iconSize: compact ? 16 : 18,
                      ),
                      SizedBox(width: spacing),
                      _ComposerSendButton(
                        isSending: isSending,
                        onPressed: onSend,
                        size: sendSize,
                        iconSize: compact ? 16 : 18,
                      ),
                    ],
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    child: voiceStatusText.isEmpty
                        ? const SizedBox.shrink()
                        : Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Row(
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeOut,
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: accentColor,
                                    shape: BoxShape.circle,
                                    boxShadow: isActive
                                        ? [
                                            BoxShadow(
                                              color: accentColor.withValues(
                                                alpha: 0.35,
                                              ),
                                              blurRadius: 18,
                                              spreadRadius: 4,
                                            ),
                                          ]
                                        : const [],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    voiceStatusText,
                                    style: AppTypography.caption.copyWith(
                                      color: accentColor,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ComposerIconButton extends StatelessWidget {
  const _ComposerIconButton({
    required this.icon,
    required this.onPressed,
    this.active = false,
    this.accentColor = const Color(0xFF2E6BFF),
    this.size = 42,
    this.iconSize = 18,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final bool active;
  final Color accentColor;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: active ? accentColor : const Color(0xFFEAF1FF),
        borderRadius: BorderRadius.circular(18),
        boxShadow: active
            ? [
                BoxShadow(
                  color: accentColor.withValues(alpha: 0.28),
                  blurRadius: 18,
                  offset: const Offset(0, 10),
                ),
              ]
            : const [],
      ),
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: Size.zero,
        onPressed: onPressed,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          transitionBuilder: (child, animation) {
            return ScaleTransition(scale: animation, child: child);
          },
          child: Icon(
            icon,
            key: ValueKey('${icon.codePoint}-$active'),
            size: iconSize,
            color: active ? CupertinoColors.white : const Color(0xFF2E6BFF),
          ),
        ),
      ),
    );
  }
}

class _ComposerSendButton extends StatelessWidget {
  const _ComposerSendButton({
    required this.isSending,
    required this.onPressed,
    this.size = 44,
    this.iconSize = 18,
  });

  final bool isSending;
  final VoidCallback onPressed;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2E6BFF), Color(0xFF7C3AED)],
        ),
      ),
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: Size.zero,
        onPressed: isSending ? null : onPressed,
        child: isSending
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CupertinoActivityIndicator(color: CupertinoColors.white),
              )
            : Icon(
                CupertinoIcons.arrow_up,
                color: CupertinoColors.white,
                size: iconSize,
              ),
      ),
    );
  }
}

class _SendingOrb extends StatelessWidget {
  const _SendingOrb();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: CupertinoColors.white.withValues(alpha: 0.70),
          borderRadius: BorderRadius.circular(999),
          boxShadow: const [
            BoxShadow(
              color: Color(0x220F172A),
              blurRadius: 16,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: const Center(child: CupertinoActivityIndicator(radius: 9)),
      ),
    );
  }
}

class _ErrorToast extends StatelessWidget {
  const _ErrorToast({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFE4E6).withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1FDC2626),
            blurRadius: 18,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Text(
        message,
        style: AppTypography.caption.copyWith(
          color: const Color(0xFF7F1D1D),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _InlinePill extends StatelessWidget {
  const _InlinePill({
    required this.label,
    required this.icon,
    this.backgroundColor = const Color(0xFFEAF1FF),
    this.iconColor = const Color(0xFF2E6BFF),
  });

  final String label;
  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: iconColor),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption.copyWith(
                color: const Color(0xFF1E293B),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _reservationLabel(String reservationType) {
  return switch (reservationType) {
    'amenity' => 'Amenity reservation',
    'guest_suite' => 'Guest suite reservation',
    'visitor_parking' => 'Visitor parking reservation',
    _ => reservationType,
  };
}

String _formatLabel(String value) {
  return value
      .replaceAll('_', ' ')
      .split(' ')
      .map(
        (part) => part.isEmpty
            ? part
            : '${part[0].toUpperCase()}${part.substring(1)}',
      )
      .join(' ');
}
