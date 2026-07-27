import 'package:flutter_test/flutter_test.dart';

import 'package:building_management_app/features/ai/local_ai/data/local_knowledge_models.dart';
import 'package:building_management_app/features/ai/local_ai/domain/ai_route_decider.dart';
import 'package:building_management_app/features/ai/local_ai/domain/local_intent_detector.dart';
import 'package:building_management_app/features/ai/local_ai/domain/local_rag_search_service.dart';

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
      faq: [
        {
          'question': 'What time do quiet hours start?',
          'answer': 'Quiet hours start at 10pm.',
        },
      ],
      reservations: const [],
      maintenanceCategories: const [],
    ),
    sync: const LocalSyncInfo(since: null, nextCursor: null, hasMore: false),
  );
}

void main() {
  test('detects action intents and marks them as cloud only', () {
    final detector = LocalIntentDetector();
    final detection = detector.detect(
      'Please create a maintenance request for a leaking sink',
    );

    expect(detection.intentType, LocalIntentType.maintenanceRequest);
    expect(detection.requiresCloudAction, isTrue);
    expect(detection.confidence, greaterThan(0.5));
  });

  test('routes confident FAQ questions to local', () {
    final detector = LocalIntentDetector();
    final search = LocalRagSearchService();
    final routeDecider = AiRouteDecider();
    final pack = _pack();
    final message = 'What time do quiet hours start?';
    final intent = detector.detect(message);
    final results = search.search(pack, message);

    final decision = routeDecider.decide(
      message: message,
      pack: pack,
      intent: intent,
      matchedResults: results,
    );

    expect(decision.route, AiRoute.local);
    expect(decision.reason, contains('confident'));
    expect(decision.matchedResults, isNotEmpty);
  });

  test('routes action requests to cloud', () {
    final detector = LocalIntentDetector();
    final search = LocalRagSearchService();
    final routeDecider = AiRouteDecider();
    final pack = _pack();
    final message = 'Book the lounge for Friday night';
    final intent = detector.detect(message);
    final results = search.search(pack, message);

    final decision = routeDecider.decide(
      message: message,
      pack: pack,
      intent: intent,
      matchedResults: results,
    );

    expect(decision.route, AiRoute.cloud);
    expect(decision.reason, contains('backend'));
  });

  test('routes to cloud when no pack exists', () {
    final detector = LocalIntentDetector();
    final routeDecider = AiRouteDecider();

    final decision = routeDecider.decide(
      message: 'What are the rules?',
      pack: null,
      intent: detector.detect('What are the rules?'),
      matchedResults: const [],
    );

    expect(decision.route, AiRoute.cloud);
    expect(decision.reason, contains('No local knowledge pack'));
  });
}
