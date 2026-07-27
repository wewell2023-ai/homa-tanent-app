import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local_knowledge_api_client.dart';
import '../data/local_knowledge_models.dart';
import '../data/local_knowledge_store.dart';
import 'ai_route_decider.dart';
import 'local_intent_detector.dart';
import 'local_rag_search_service.dart';
import 'on_device_model_runtime.dart';
import 'on_device_model_runtime_selector.dart';

final localAiRuntimeProvider = Provider<LocalAiRuntime>((ref) {
  return LocalAiRuntime(
    apiClient: ref.watch(localKnowledgeApiClientProvider),
    store: ref.watch(localKnowledgeStoreProvider),
    searchService: ref.watch(localRagSearchServiceProvider),
    intentDetector: ref.watch(localIntentDetectorProvider),
    routeDecider: ref.watch(aiRouteDeciderProvider),
    modelRuntime: ref.watch(onDeviceModelRuntimeProvider),
  );
});

enum LocalAiResponseOrigin { localModel, localExtract, cloud }

extension LocalAiResponseOriginX on LocalAiResponseOrigin {
  String get value => switch (this) {
    LocalAiResponseOrigin.localModel => 'local_model',
    LocalAiResponseOrigin.localExtract => 'local_extract',
    LocalAiResponseOrigin.cloud => 'cloud',
  };
}

class LocalAiRuntimeResult {
  const LocalAiRuntimeResult({
    required this.origin,
    required this.routeDecision,
    required this.intent,
    required this.sourceExcerpts,
    required this.answer,
    this.cloudInstruction,
    this.packVersion,
    this.modelStatus,
    this.modelResponse,
  });

  final LocalAiResponseOrigin origin;
  final AiRouteDecision routeDecision;
  final LocalIntentDetection intent;
  final List<LocalAiSearchResult> sourceExcerpts;
  final String answer;
  final String? cloudInstruction;
  final String? packVersion;
  final OnDeviceModelStatus? modelStatus;
  final OnDeviceModelResponse? modelResponse;

  List<LocalAiSearchResult> get searchResults => sourceExcerpts;
}

class LocalAiRuntime {
  LocalAiRuntime({
    required LocalKnowledgeApiClient apiClient,
    required LocalKnowledgeStore store,
    required LocalRagSearchService searchService,
    required LocalIntentDetector intentDetector,
    required AiRouteDecider routeDecider,
    required OnDeviceModelRuntime modelRuntime,
  }) : _apiClient = apiClient,
       _store = store,
       _searchService = searchService,
       _intentDetector = intentDetector,
       _routeDecider = routeDecider,
       _modelRuntime = modelRuntime;

  final LocalKnowledgeApiClient _apiClient;
  final LocalKnowledgeStore _store;
  final LocalRagSearchService _searchService;
  final LocalIntentDetector _intentDetector;
  final AiRouteDecider _routeDecider;
  final OnDeviceModelRuntime _modelRuntime;

  Future<LocalKnowledgePack?> syncPack({
    String? buildingId,
    DateTime? since,
    bool includeEmbeddings = false,
  }) async {
    final pack = await _apiClient.fetchPack(
      buildingId: buildingId,
      since: since,
      includeEmbeddings: includeEmbeddings,
    );
    await _store.save(pack);
    return pack;
  }

  Future<LocalAiRuntimeResult> processMessage(
    String message, {
    String? buildingId,
    DateTime? since,
    bool includeEmbeddings = false,
  }) async {
    var pack = await _store.load();
    if (pack == null ||
        (buildingId != null &&
            buildingId.isNotEmpty &&
            pack.scope.buildingId != buildingId)) {
      if (buildingId != null && buildingId.isNotEmpty) {
        try {
          pack = await syncPack(
            buildingId: buildingId,
            since: since,
            includeEmbeddings: includeEmbeddings,
          );
        } catch (_) {
          pack = await _store.load();
        }
      }
    }

    final intent = _intentDetector.detect(message);
    final matches = _searchService.search(pack, message);
    final decision = _routeDecider.decide(
      message: message,
      pack: pack,
      intent: intent,
      matchedResults: matches,
    );

    if (decision.route == AiRoute.local && matches.isNotEmpty) {
      final sourceExcerpts = _buildSourceExcerpts(matches);
      final modelStatus = await _modelRuntime.getStatus();
      OnDeviceModelResponse? modelResponse;

      if (modelStatus.ready) {
        try {
          modelResponse = await _modelRuntime.generate(
            OnDeviceModelRequest(
              prompt: message,
              systemPrompt: _systemPrompt(),
              contextExcerpts: sourceExcerpts,
              maxTokens: 256,
              temperature: 0.2,
              metadata: {
                'building_id': pack?.scope.buildingId,
                'pack_version': pack?.version,
                'route_reason': decision.reason,
              },
            ),
          );
        } catch (_) {
          modelResponse = null;
        }
      }

      final modelText = modelResponse?.text.trim() ?? '';
      if (modelResponse != null && modelText.isNotEmpty) {
        return LocalAiRuntimeResult(
          origin: LocalAiResponseOrigin.localModel,
          routeDecision: decision,
          intent: intent,
          sourceExcerpts: matches,
          answer: modelResponse.text,
          packVersion: pack?.version,
          modelStatus: modelStatus,
          modelResponse: modelResponse,
        );
      }

      return LocalAiRuntimeResult(
        origin: LocalAiResponseOrigin.localExtract,
        routeDecision: decision,
        intent: intent,
        sourceExcerpts: matches,
        answer: _buildLocalAnswer(matches),
        packVersion: pack?.version,
        modelStatus: modelStatus,
        modelResponse: modelResponse,
      );
    }

    return LocalAiRuntimeResult(
      origin: LocalAiResponseOrigin.cloud,
      routeDecision: decision,
      intent: intent,
      sourceExcerpts: matches,
      answer:
          'This request should be routed to the cloud assistant for validation and response.',
      cloudInstruction: _cloudInstruction(decision.reason),
      packVersion: pack?.version,
    );
  }

  String _buildLocalAnswer(List<LocalAiSearchResult> matches) {
    final topMatches = matches.take(3).toList();
    final excerpts = topMatches
        .map((result) => '• ${result.title}: ${result.excerpt}')
        .join('\n');
    return 'Based on the building information I found:\n$excerpts';
  }

  List<String> _buildSourceExcerpts(List<LocalAiSearchResult> matches) {
    return matches
        .take(3)
        .map(
          (result) =>
              '[${result.sourceType}] ${result.title}: ${result.excerpt}',
        )
        .toList();
  }

  String _systemPrompt() {
    return 'You are a read-only building assistant. Answer only from the provided local excerpts. Do not invent facts, do not suggest actions, and keep the answer grounded in the excerpts.';
  }

  String _cloudInstruction(String reason) {
    return 'Route to backend/cloud assistant. Reason: $reason';
  }
}
