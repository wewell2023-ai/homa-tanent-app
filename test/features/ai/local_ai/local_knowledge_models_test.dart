import 'package:flutter_test/flutter_test.dart';

import 'package:building_management_app/features/ai/local_ai/data/local_knowledge_models.dart';

void main() {
  test('LocalKnowledgePack parses and preserves metadata', () {
    final pack = LocalKnowledgePack.fromJson({
      'version': 'v1',
      'generated_at': '2026-07-04T12:00:00Z',
      'scope': {
        'building_id': 'b-1',
        'user_id': 'u-1',
        'role': 'resident',
        'audience': 'resident',
        'extra_scope': 'kept',
      },
      'permissions': {
        'can_use_local_ai': true,
        'can_use_cloud_ai': false,
        'can_sync_documents': true,
      },
      'building': {
        'id': 'b-1',
        'name': 'Harbor House',
        'timezone': 'America/Vancouver',
        'address': '123 Main St',
      },
      'resident': {
        'id': 'u-1',
        'units': [
          {
            'id': 'unit-1',
            'unit_number': '101',
            'floor': '1',
            'role': 'tenant',
            'is_primary': true,
            'updated_at': '2026-07-04T12:00:00Z',
          },
        ],
        'parking_stalls': [],
        'storage_lockers': [],
      },
      'knowledge': {
        'announcements': [
          {
            'id': 'a-1',
            'title': 'Pool closing',
            'body': 'Pool is closed for cleaning.',
            'audience': 'resident',
            'audiences': ['resident'],
            'all_units': true,
            'pinned': true,
            'starts_at': null,
            'expires_at': null,
            'updated_at': '2026-07-04T12:00:00Z',
          },
        ],
        'amenities': [],
        'rules': [
          {'title': 'Noise', 'content': 'Quiet hours start at 10pm.'},
        ],
        'documents': [
          {
            'id': 'd-1',
            'title': 'Handbook',
            'summary': 'Resident handbook summary',
          },
        ],
        'document_chunks': [
          {
            'id': 'c-1',
            'document_id': 'd-1',
            'title': 'Handbook chunk',
            'chunk_index': 0,
            'content': 'Quiet hours start at 10pm.',
            'content_hash': 'hash',
            'visibility': 'resident',
            'audience': 'resident',
            'updated_at': '2026-07-04T12:00:00Z',
            'embedding': [0.1, 0.2],
          },
        ],
        'faq': [],
        'reservations': [],
        'maintenance_categories': [
          {'id': 'plumbing', 'label': 'Plumbing'},
        ],
      },
      'sync': {
        'since': '2026-07-04T12:00:00Z',
        'next_cursor': 'cursor-1',
        'has_more': false,
      },
      'unexpected_field': 'kept',
    });

    expect(pack.version, 'v1');
    expect(pack.metadata['unexpected_field'], 'kept');
    expect(pack.scope.metadata['extra_scope'], 'kept');
    expect(pack.knowledge.announcements, hasLength(1));
    expect(pack.knowledge.documentChunks.first.embedding, [0.1, 0.2]);
    expect(pack.toJson()['metadata'], isNotNull);
  });
}
