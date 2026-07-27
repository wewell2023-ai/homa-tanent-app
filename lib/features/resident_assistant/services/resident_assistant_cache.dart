import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'resident_assistant_service.dart';

class ResidentAssistantCache {
  static const _conversationsKey = 'resident_assistant_conversations';
  static const _lastSessionKey = 'resident_assistant_last_session_id';

  String _conversationKey(String sessionId) =>
      'resident_assistant_conversation_$sessionId';

  Future<void> saveLastSessionId(String? sessionId) async {
    final prefs = await SharedPreferences.getInstance();
    if (sessionId == null || sessionId.isEmpty) {
      await prefs.remove(_lastSessionKey);
      return;
    }

    await prefs.setString(_lastSessionKey, sessionId);
  }

  Future<String?> readLastSessionId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_lastSessionKey);
  }

  Future<void> saveConversations(
    List<ResidentAssistantConversation> conversations,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _conversationsKey,
      jsonEncode(conversations.map((conversation) => conversation.toJson()).toList()),
    );
  }

  Future<List<ResidentAssistantConversation>> readConversations() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_conversationsKey);
    if (raw == null || raw.isEmpty) {
      return const [];
    }

    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      return const [];
    }

    return decoded
        .whereType<Map>()
        .map(
          (item) => ResidentAssistantConversation.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList();
  }

  Future<void> saveConversation(
    ResidentAssistantConversation conversation,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _conversationKey(conversation.id),
      jsonEncode(conversation.toJson()),
    );
    final conversations = await readConversations();
    final index = conversations.indexWhere((item) => item.id == conversation.id);
    if (index >= 0) {
      conversations[index] = conversation;
    } else {
      conversations.insert(0, conversation);
    }
    await saveConversations(conversations);
  }

  Future<ResidentAssistantConversation?> readConversation(String sessionId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_conversationKey(sessionId));
    if (raw == null || raw.isEmpty) {
      return null;
    }

    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      return null;
    }

    return ResidentAssistantConversation.fromJson(
      Map<String, dynamic>.from(decoded),
    );
  }

  Future<void> clearConversation(String sessionId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_conversationKey(sessionId));
  }
}
