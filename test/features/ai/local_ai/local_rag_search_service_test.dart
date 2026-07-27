import 'package:flutter_test/flutter_test.dart';

import 'package:building_management_app/features/ai/local_ai/data/local_knowledge_models.dart';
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
      announcements: [
        LocalAnnouncementKnowledge(
          id: 'a-1',
          title: 'Pool hours',
          body: 'The pool is open from 6am to 10pm.',
          audience: 'resident',
          audiences: const ['resident'],
          allUnits: true,
          pinned: false,
          startsAt: null,
          expiresAt: null,
          updatedAt: DateTime.now().toUtc(),
        ),
      ],
      amenities: [
        LocalAmenityKnowledge(
          id: 'amenity-1',
          name: 'Rooftop Lounge',
          type: 'lounge',
          description: 'Reserve the rooftop lounge for private events.',
          isReservable: true,
          reservationRules: const {'max_duration_hours': 2},
          feeRules: const {},
          updatedAt: DateTime.now().toUtc(),
        ),
      ],
      rules: [
        {'title': 'Quiet Hours', 'content': 'Quiet hours start at 10pm.'},
      ],
      documents: [
        {
          'id': 'd-1',
          'title': 'Resident Handbook',
          'summary': 'Quiet hours, parking, and amenity rules.',
        },
      ],
      documentChunks: [
        LocalDocumentChunk(
          id: 'c-1',
          documentId: 'd-1',
          title: 'Quiet hours chunk',
          chunkIndex: 0,
          content:
              'Quiet hours for the rooftop lounge start at 10pm and end at 7am.',
          contentHash: 'hash',
          visibility: 'resident',
          audience: 'resident',
          updatedAt: DateTime.now().toUtc(),
        ),
      ],
      faq: [
        {
          'question': 'What time do quiet hours start?',
          'answer': 'Quiet hours start at 10pm.',
        },
      ],
      reservations: [
        LocalReservationKnowledge(
          id: 'r-1',
          amenityId: 'amenity-1',
          amenityName: 'Rooftop Lounge',
          status: 'confirmed',
          startsAt: DateTime.now().toUtc(),
          endsAt: DateTime.now().toUtc(),
          unitId: 'unit-1',
          updatedAt: DateTime.now().toUtc(),
        ),
      ],
      maintenanceCategories: [
        LocalMaintenanceCategoryKnowledge(id: 'plumbing', label: 'Plumbing'),
      ],
    ),
    sync: const LocalSyncInfo(since: null, nextCursor: null, hasMore: false),
  );
}

void main() {
  test('returns ranked keyword matches across local content', () {
    final service = LocalRagSearchService();
    final results = service.search(_pack(), 'quiet hours');

    expect(results, isNotEmpty);
    expect(
      results.any(
        (result) =>
            result.sourceType == 'announcement' || result.sourceType == 'rule',
      ),
      isTrue,
    );
    expect(results.first.excerpt, contains('quiet hours'));
  });

  test('searches document chunks and amenity content', () {
    final service = LocalRagSearchService();
    final results = service.search(_pack(), 'rooftop lounge');

    expect(results, isNotEmpty);
    expect(results.any((result) => result.sourceType == 'amenity'), isTrue);
    expect(
      results.any((result) => result.sourceType == 'document_chunk'),
      isTrue,
    );
  });
}
