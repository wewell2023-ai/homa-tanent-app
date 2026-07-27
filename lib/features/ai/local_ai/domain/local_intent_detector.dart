import 'package:flutter_riverpod/flutter_riverpod.dart';

final localIntentDetectorProvider = Provider<LocalIntentDetector>((ref) {
  return LocalIntentDetector();
});

enum LocalIntentType {
  unknown,
  maintenanceRequest,
  amenityReservation,
  visitorParking,
  messageManagement,
  lostItem,
  foundItem,
}

class LocalIntentDetection {
  const LocalIntentDetection({
    required this.intentType,
    required this.confidence,
    required this.requiresCloudAction,
    required this.matchedKeywords,
  });

  final LocalIntentType intentType;
  final double confidence;
  final bool requiresCloudAction;
  final List<String> matchedKeywords;
}

class LocalIntentDetector {
  static const _keywords = <LocalIntentType, List<String>>{
    LocalIntentType.maintenanceRequest: [
      'maintenance',
      'repair',
      'fix',
      'broken',
      'leak',
      'leaking',
      'issue',
      'request',
    ],
    LocalIntentType.amenityReservation: [
      'reserve',
      'reservation',
      'book',
      'booking',
      'amenity',
      'pool',
      'gym',
      'lounge',
    ],
    LocalIntentType.visitorParking: [
      'visitor parking',
      'visitor pass',
      'parking pass',
      'guest parking',
      'visitor',
    ],
    LocalIntentType.messageManagement: [
      'message',
      'chat',
      'send',
      'reply',
      'conversation',
      'notification',
    ],
    LocalIntentType.lostItem: ['lost item', 'lost', 'misplaced'],
    LocalIntentType.foundItem: ['found item', 'found', 'picked up'],
  };

  LocalIntentDetection detect(String message) {
    final normalized = message.toLowerCase();
    LocalIntentType detected = LocalIntentType.unknown;
    final matched = <String>[];
    var confidence = 0.25;

    for (final entry in _keywords.entries) {
      final hits = entry.value.where(normalized.contains).toList();
      if (hits.isEmpty) {
        continue;
      }

      final score = 0.55 + (hits.length * 0.12);
      if (score > confidence) {
        detected = entry.key;
        confidence = score.clamp(0.0, 1.0);
        matched
          ..clear()
          ..addAll(hits);
      }
    }

    final requiresCloudAction = detected != LocalIntentType.unknown;

    return LocalIntentDetection(
      intentType: detected,
      confidence: confidence,
      requiresCloudAction: requiresCloudAction,
      matchedKeywords: matched,
    );
  }
}
