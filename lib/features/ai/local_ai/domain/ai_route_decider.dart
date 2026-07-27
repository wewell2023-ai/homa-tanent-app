import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local_knowledge_models.dart';
import 'local_rag_search_service.dart';
import 'local_intent_detector.dart';

final aiRouteDeciderProvider = Provider<AiRouteDecider>((ref) {
  return AiRouteDecider();
});

enum AiRoute { local, cloud }

class AiRouteDecision {
  const AiRouteDecision({
    required this.route,
    required this.reason,
    required this.confidence,
    required this.matchedResults,
  });

  final AiRoute route;
  final String reason;
  final double confidence;
  final List<LocalAiSearchResult> matchedResults;
}

class AiRouteDecider {
  static const _liveDataSignals = <String>[
    'now',
    'today',
    'latest',
    'current',
    'currently',
    'open right now',
    'available',
    'vacancy',
    'vacant',
    'who lives',
    'who is in',
    'what changed',
    'live',
    'fresh',
  ];

  static const _complexSignals = <String>[
    'analyze',
    'analysis',
    'compare',
    'recommend',
    'explain why',
    'why is',
    'summarize',
    'forecast',
  ];

  AiRouteDecision decide({
    required String message,
    required LocalKnowledgePack? pack,
    required LocalIntentDetection intent,
    required List<LocalAiSearchResult> matchedResults,
  }) {
    if (pack == null) {
      return const AiRouteDecision(
        route: AiRoute.cloud,
        reason: 'No local knowledge pack is available.',
        confidence: 0.0,
        matchedResults: [],
      );
    }

    final normalized = message.toLowerCase();

    if (intent.requiresCloudAction) {
      return AiRouteDecision(
        route: AiRoute.cloud,
        reason:
            'The message appears to request an action that must go through the backend.',
        confidence: intent.confidence.clamp(0.0, 1.0),
        matchedResults: matchedResults,
      );
    }

    if (_containsAny(normalized, _complexSignals)) {
      return AiRouteDecision(
        route: AiRoute.cloud,
        reason: 'The request looks like a complex reasoning task.',
        confidence: 0.55,
        matchedResults: matchedResults,
      );
    }

    if (_containsAny(normalized, _liveDataSignals)) {
      return AiRouteDecision(
        route: AiRoute.cloud,
        reason:
            'The request appears to depend on live or rapidly changing data.',
        confidence: 0.65,
        matchedResults: matchedResults,
      );
    }

    if (matchedResults.isEmpty) {
      return const AiRouteDecision(
        route: AiRoute.cloud,
        reason: 'No strong local match was found.',
        confidence: 0.15,
        matchedResults: [],
      );
    }

    final topScore = matchedResults.first.score;
    if (topScore < 1.5) {
      return AiRouteDecision(
        route: AiRoute.cloud,
        reason: 'Local search confidence is too low.',
        confidence: topScore.clamp(0.0, 1.0),
        matchedResults: matchedResults,
      );
    }

    return AiRouteDecision(
      route: AiRoute.local,
      reason: 'Local search found a confident, read-only answer.',
      confidence: topScore.clamp(0.0, 1.0),
      matchedResults: matchedResults,
    );
  }
}

bool _containsAny(String message, List<String> phrases) {
  return phrases.any(message.contains);
}
