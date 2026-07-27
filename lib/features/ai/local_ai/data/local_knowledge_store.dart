import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'local_knowledge_models.dart';

final localKnowledgeStoreProvider = Provider<LocalKnowledgeStore>((ref) {
  return LocalKnowledgeStore();
});

class LocalKnowledgeStore {
  static const _packKey = 'local_knowledge_pack_v1';
  static const _versionKey = 'local_knowledge_pack_version_v1';
  static const _generatedAtKey = 'local_knowledge_pack_generated_at_v1';
  static const _savedAtKey = 'local_knowledge_pack_saved_at_v1';

  Future<void> save(LocalKnowledgePack pack) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_packKey, jsonEncode(pack.toJson()));
    await prefs.setString(_versionKey, pack.version);
    await prefs.setString(
      _generatedAtKey,
      pack.generatedAt?.toIso8601String() ?? '',
    );
    await prefs.setString(_savedAtKey, DateTime.now().toIso8601String());
  }

  Future<LocalKnowledgePack?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_packKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }

    try {
      return LocalKnowledgePack.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  Future<String?> version() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_versionKey);
  }

  Future<DateTime?> generatedAt() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_generatedAtKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    return DateTime.tryParse(raw);
  }

  Future<DateTime?> savedAt() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_savedAtKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    return DateTime.tryParse(raw);
  }

  Future<bool> isStale({Duration maxAge = const Duration(hours: 24)}) async {
    final generatedAt = await this.generatedAt();
    final savedAtValue = await savedAt();
    final anchor = generatedAt ?? savedAtValue;
    if (anchor == null) return true;
    return DateTime.now().difference(anchor) > maxAge;
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_packKey);
    await prefs.remove(_versionKey);
    await prefs.remove(_generatedAtKey);
    await prefs.remove(_savedAtKey);
  }
}
