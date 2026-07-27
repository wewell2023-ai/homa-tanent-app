import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:building_management_app/features/ai/local_ai/data/local_knowledge_api_client.dart';
import 'package:building_management_app/features/ai/local_ai/data/local_knowledge_models.dart';
import 'package:building_management_app/features/ai/local_ai/data/local_knowledge_store.dart';
import 'package:building_management_app/features/ai/local_ai/domain/ai_route_decider.dart';
import 'package:building_management_app/features/ai/local_ai/domain/local_ai_runtime.dart';
import 'package:building_management_app/features/ai/local_ai/domain/local_intent_detector.dart';
import 'package:building_management_app/features/ai/local_ai/domain/local_rag_search_service.dart';
import 'package:building_management_app/features/ai/local_ai/domain/on_device_model_runtime.dart';

LocalKnowledgePack _pack() {
  return LocalKnowledgePack(
    version: 'v1',
    generatedAt: DateTime.now().toUtc(),
    scope: const LocalKnowledgeScope(
      buildingId: 'b-1',
      userId: 'u-1',
      role: 'resident',
      audience: 'resident',
    ),
    permissions: const LocalKnowledgePermissions(
      canUseLocalAi: true,
      canUseCloudAi: false,
      canSyncDocuments: true,
    ),
    building: const LocalBuildingInfo(
      id: 'b-1',
      name: 'Harbor House',
      timezone: 'America/Vancouver',
      address: '123 Main St',
    ),
    resident: const LocalResidentInfo(
      id: 'u-1',
      units: [],
      parkingStalls: [],
      storageLockers: [],
    ),
    knowledge: LocalKnowledgeSection(
      announcements: const [],
      amenities: const [],
      rules: [
        {'title': 'Quiet Hours', 'content': 'Quiet hours start at 10pm.'},
      ],
      documents: const [],
      documentChunks: const [],
      faq: const [],
      reservations: const [],
      maintenanceCategories: const [],
    ),
    sync: const LocalSyncInfo(since: null, nextCursor: null, hasMore: false),
  );
}

class RecordingOnDeviceModelRuntime implements OnDeviceModelRuntime {
  RecordingOnDeviceModelRuntime({
    required this.status,
    this.response,
    this.throwOnGenerate = false,
  });

  OnDeviceModelStatus status;
  OnDeviceModelResponse? response;
  final bool throwOnGenerate;

  int getStatusCalls = 0;
  int generateCalls = 0;
  int warmUpCalls = 0;
  int cancelCalls = 0;
  OnDeviceModelRequest? lastRequest;

  @override
  Future<OnDeviceModelStatus> getStatus() async {
    getStatusCalls += 1;
    return status;
  }

  @override
  Future<OnDeviceModelResponse> generate(OnDeviceModelRequest request) async {
    generateCalls += 1;
    lastRequest = request;
    if (throwOnGenerate) {
      throw StateError('generate failed');
    }
    return response ??
        OnDeviceModelResponse(
          text: '',
          confidence: 0.0,
          modelName: status.modelName,
          runtimeName: status.runtimeName,
        );
  }

  @override
  Future<void> warmUp() async {
    warmUpCalls += 1;
  }

  @override
  Future<void> cancel() async {
    cancelCalls += 1;
  }
}

OnDeviceModelStatus _readyStatus({
  String modelName = 'mock-source-grounded-model-v1',
  String runtimeName = 'mock',
}) {
  return OnDeviceModelStatus(
    available: true,
    downloaded: true,
    warmingUp: false,
    ready: true,
    unsupported: false,
    reason: 'Ready',
    modelName: modelName,
    runtimeName: runtimeName,
  );
}

OnDeviceModelStatus _unavailableStatus({String reason = 'Unavailable'}) {
  return OnDeviceModelStatus(
    available: false,
    downloaded: false,
    warmingUp: false,
    ready: false,
    unsupported: true,
    reason: reason,
    modelName: 'none',
    runtimeName: 'none',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('local route uses on-device runtime when ready', () async {
    final store = LocalKnowledgeStore();
    await store.save(_pack());
    final runtime = RecordingOnDeviceModelRuntime(
      status: _readyStatus(),
      response: const OnDeviceModelResponse(
        text: 'Based on local building information: Quiet hours start at 10pm.',
        confidence: 0.91,
        tokensUsed: 12,
        latencyMs: 3,
        modelName: 'mock-source-grounded-model-v1',
        runtimeName: 'mock',
      ),
    );

    final result = await LocalAiRuntime(
      apiClient: LocalKnowledgeApiClient(Dio()),
      store: store,
      searchService: LocalRagSearchService(),
      intentDetector: LocalIntentDetector(),
      routeDecider: AiRouteDecider(),
      modelRuntime: runtime,
    ).processMessage('What are the quiet hours?');

    expect(result.origin, LocalAiResponseOrigin.localModel);
    expect(result.answer, contains('Quiet hours start at 10pm'));
    expect(result.modelStatus?.ready, isTrue);
    expect(runtime.getStatusCalls, 1);
    expect(runtime.generateCalls, 1);
    expect(result.sourceExcerpts, isNotEmpty);
  });

  test(
    'local route falls back to extractive answer when model unavailable',
    () async {
      final store = LocalKnowledgeStore();
      await store.save(_pack());
      final runtime = RecordingOnDeviceModelRuntime(
        status: _unavailableStatus(),
      );

      final result = await LocalAiRuntime(
        apiClient: LocalKnowledgeApiClient(Dio()),
        store: store,
        searchService: LocalRagSearchService(),
        intentDetector: LocalIntentDetector(),
        routeDecider: AiRouteDecider(),
        modelRuntime: runtime,
      ).processMessage('What are the quiet hours?');

      expect(result.origin, LocalAiResponseOrigin.localExtract);
      expect(
        result.answer,
        contains('Based on the building information I found'),
      );
      expect(result.modelStatus?.unsupported, isTrue);
      expect(runtime.getStatusCalls, 1);
      expect(runtime.generateCalls, 0);
    },
  );

  test('cloud route does not call model runtime', () async {
    final runtime = RecordingOnDeviceModelRuntime(
      status: _readyStatus(),
      response: const OnDeviceModelResponse(
        text: 'Should not be used',
        confidence: 0.9,
        modelName: 'mock-source-grounded-model-v1',
        runtimeName: 'mock',
      ),
    );

    final result = await LocalAiRuntime(
      apiClient: LocalKnowledgeApiClient(Dio()),
      store: LocalKnowledgeStore(),
      searchService: LocalRagSearchService(),
      intentDetector: LocalIntentDetector(),
      routeDecider: AiRouteDecider(),
      modelRuntime: runtime,
    ).processMessage('Please create a maintenance request');

    expect(result.origin, LocalAiResponseOrigin.cloud);
    expect(runtime.getStatusCalls, 0);
    expect(runtime.generateCalls, 0);
  });

  test(
    'action request routes to cloud and does not call model runtime',
    () async {
      final runtime = RecordingOnDeviceModelRuntime(
        status: _readyStatus(),
        response: const OnDeviceModelResponse(
          text: 'Should not be used',
          confidence: 0.9,
          modelName: 'mock-source-grounded-model-v1',
          runtimeName: 'mock',
        ),
      );

      final result = await LocalAiRuntime(
        apiClient: LocalKnowledgeApiClient(Dio()),
        store: LocalKnowledgeStore(),
        searchService: LocalRagSearchService(),
        intentDetector: LocalIntentDetector(),
        routeDecider: AiRouteDecider(),
        modelRuntime: runtime,
      ).processMessage('Book the lounge for Friday night');

      expect(result.origin, LocalAiResponseOrigin.cloud);
      expect(result.routeDecision.route, AiRoute.cloud);
      expect(runtime.getStatusCalls, 0);
      expect(runtime.generateCalls, 0);
    },
  );

  test('empty model output falls back to extractive answer', () async {
    final store = LocalKnowledgeStore();
    await store.save(_pack());
    final runtime = RecordingOnDeviceModelRuntime(
      status: _readyStatus(),
      response: const OnDeviceModelResponse(
        text: '',
        confidence: 0.0,
        modelName: 'mock-source-grounded-model-v1',
        runtimeName: 'mock',
      ),
    );

    final result = await LocalAiRuntime(
      apiClient: LocalKnowledgeApiClient(Dio()),
      store: store,
      searchService: LocalRagSearchService(),
      intentDetector: LocalIntentDetector(),
      routeDecider: AiRouteDecider(),
      modelRuntime: runtime,
    ).processMessage('What are the quiet hours?');

    expect(result.origin, LocalAiResponseOrigin.localExtract);
    expect(
      result.answer,
      contains('Based on the building information I found'),
    );
    expect(runtime.getStatusCalls, 1);
    expect(runtime.generateCalls, 1);
  });
}
