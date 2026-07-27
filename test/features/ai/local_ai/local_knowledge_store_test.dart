import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:building_management_app/features/ai/local_ai/data/local_knowledge_models.dart';
import 'package:building_management_app/features/ai/local_ai/data/local_knowledge_store.dart';

LocalKnowledgePack _pack({DateTime? generatedAt}) {
  return LocalKnowledgePack(
    version: 'v1',
    generatedAt: generatedAt ?? DateTime.now().toUtc(),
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
    knowledge: const LocalKnowledgeSection(
      announcements: [],
      amenities: [],
      rules: [],
      documents: [],
      documentChunks: [],
      faq: [],
      reservations: [],
      maintenanceCategories: [],
    ),
    sync: const LocalSyncInfo(since: null, nextCursor: null, hasMore: false),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('save and load round-trip the latest pack', () async {
    final store = LocalKnowledgeStore();
    final pack = _pack();

    await store.save(pack);

    final loaded = await store.load();

    expect(loaded, isNotNull);
    expect(loaded!.version, 'v1');
    expect(await store.version(), 'v1');
    expect(await store.isStale(maxAge: const Duration(days: 1)), isFalse);
  });

  test('clear removes the stored pack', () async {
    final store = LocalKnowledgeStore();

    await store.save(_pack());
    await store.clear();

    expect(await store.load(), isNull);
    expect(await store.version(), isNull);
  });

  test('isStale returns true for old packs', () async {
    final store = LocalKnowledgeStore();
    await store.save(
      _pack(
        generatedAt: DateTime.now().toUtc().subtract(const Duration(days: 2)),
      ),
    );

    expect(await store.isStale(maxAge: const Duration(days: 1)), isTrue);
  });
}
