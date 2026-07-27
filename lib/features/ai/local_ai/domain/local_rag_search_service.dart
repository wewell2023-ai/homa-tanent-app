import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local_knowledge_models.dart';

final localRagSearchServiceProvider = Provider<LocalRagSearchService>((ref) {
  return LocalRagSearchService();
});

class LocalAiSearchResult {
  const LocalAiSearchResult({
    required this.sourceType,
    required this.title,
    required this.excerpt,
    required this.score,
    required this.metadata,
  });

  final String sourceType;
  final String title;
  final String excerpt;
  final double score;
  final Map<String, dynamic> metadata;
}

class LocalRagSearchService {
  List<LocalAiSearchResult> search(
    LocalKnowledgePack? pack,
    String query, {
    int limit = 5,
  }) {
    if (pack == null) return const [];

    final normalizedQuery = _normalize(query);
    if (normalizedQuery.isEmpty) return const [];
    final queryTokens = _tokens(normalizedQuery);
    if (queryTokens.isEmpty) return const [];

    final results = <LocalAiSearchResult>[
      ..._searchDocuments(pack.knowledge.documents, query, queryTokens),
      ..._searchChunks(pack.knowledge.documentChunks, query, queryTokens),
      ..._searchAnnouncements(pack.knowledge.announcements, query, queryTokens),
      ..._searchAmenities(pack.knowledge.amenities, query, queryTokens),
      ..._searchRules(pack.knowledge.rules, query, queryTokens),
      ..._searchFaq(pack.knowledge.faq, query, queryTokens),
      ..._searchReservations(pack.knowledge.reservations, query, queryTokens),
      ..._searchMaintenanceCategories(
        pack.knowledge.maintenanceCategories,
        query,
        queryTokens,
      ),
    ];

    results.sort((a, b) {
      final scoreCompare = b.score.compareTo(a.score);
      if (scoreCompare != 0) return scoreCompare;
      return a.title.compareTo(b.title);
    });

    return results.take(limit).toList();
  }

  List<LocalAiSearchResult> _searchDocuments(
    List<Map<String, dynamic>> documents,
    String query,
    List<String> tokens,
  ) {
    return documents
        .map(
          (document) => _result(
            sourceType: 'document',
            title: document['title']?.toString() ?? 'Document',
            text:
                [
                      document['title'],
                      document['summary'],
                      document['document_type'],
                    ]
                    .where((part) => part != null)
                    .map((part) => part.toString())
                    .join(' '),
            query: query,
            tokens: tokens,
            metadata: document,
          ),
        )
        .whereType<LocalAiSearchResult>()
        .toList();
  }

  List<LocalAiSearchResult> _searchChunks(
    List<LocalDocumentChunk> chunks,
    String query,
    List<String> tokens,
  ) {
    return chunks
        .map(
          (chunk) => _result(
            sourceType: 'document_chunk',
            title: chunk.title,
            text: '${chunk.title} ${chunk.content}',
            query: query,
            tokens: tokens,
            metadata: chunk.toJson(),
          ),
        )
        .whereType<LocalAiSearchResult>()
        .toList();
  }

  List<LocalAiSearchResult> _searchAnnouncements(
    List<LocalAnnouncementKnowledge> announcements,
    String query,
    List<String> tokens,
  ) {
    return announcements
        .map(
          (announcement) => _result(
            sourceType: 'announcement',
            title: announcement.title,
            text: '${announcement.title} ${announcement.body}',
            query: query,
            tokens: tokens,
            metadata: announcement.toJson(),
          ),
        )
        .whereType<LocalAiSearchResult>()
        .toList();
  }

  List<LocalAiSearchResult> _searchAmenities(
    List<LocalAmenityKnowledge> amenities,
    String query,
    List<String> tokens,
  ) {
    return amenities
        .map(
          (amenity) => _result(
            sourceType: 'amenity',
            title: amenity.name,
            text:
                '${amenity.name} ${amenity.description ?? ''} ${jsonish(amenity.reservationRules)} ${jsonish(amenity.feeRules)}',
            query: query,
            tokens: tokens,
            metadata: amenity.toJson(),
          ),
        )
        .whereType<LocalAiSearchResult>()
        .toList();
  }

  List<LocalAiSearchResult> _searchRules(
    List<Map<String, dynamic>> rules,
    String query,
    List<String> tokens,
  ) {
    return rules
        .map(
          (rule) => _result(
            sourceType: 'rule',
            title: rule['title']?.toString() ?? 'Rule',
            text: [rule['title'], rule['content'], rule['type']]
                .where((part) => part != null)
                .map((part) => part.toString())
                .join(' '),
            query: query,
            tokens: tokens,
            metadata: rule,
          ),
        )
        .whereType<LocalAiSearchResult>()
        .toList();
  }

  List<LocalAiSearchResult> _searchFaq(
    List<Map<String, dynamic>> faq,
    String query,
    List<String> tokens,
  ) {
    return faq
        .map(
          (item) => _result(
            sourceType: 'faq',
            title:
                item['question']?.toString() ??
                item['title']?.toString() ??
                'FAQ',
            text: '${item['question'] ?? ''} ${item['answer'] ?? ''}',
            query: query,
            tokens: tokens,
            metadata: item,
          ),
        )
        .whereType<LocalAiSearchResult>()
        .toList();
  }

  List<LocalAiSearchResult> _searchReservations(
    List<LocalReservationKnowledge> reservations,
    String query,
    List<String> tokens,
  ) {
    return reservations
        .map(
          (reservation) => _result(
            sourceType: 'reservation',
            title: reservation.amenityName ?? 'Reservation',
            text:
                '${reservation.amenityName ?? ''} ${reservation.status} ${reservation.unitId ?? ''}',
            query: query,
            tokens: tokens,
            metadata: reservation.toJson(),
          ),
        )
        .whereType<LocalAiSearchResult>()
        .toList();
  }

  List<LocalAiSearchResult> _searchMaintenanceCategories(
    List<LocalMaintenanceCategoryKnowledge> categories,
    String query,
    List<String> tokens,
  ) {
    return categories
        .map(
          (category) => _result(
            sourceType: 'maintenance_category',
            title: category.label,
            text: category.label,
            query: query,
            tokens: tokens,
            metadata: category.toJson(),
          ),
        )
        .whereType<LocalAiSearchResult>()
        .toList();
  }

  LocalAiSearchResult? _result({
    required String sourceType,
    required String title,
    required String text,
    required String query,
    required List<String> tokens,
    required Map<String, dynamic> metadata,
  }) {
    final normalizedText = _normalize(text);
    final normalizedQuery = _normalize(query);
    if (normalizedText.isEmpty) return null;

    final tokenHits = tokens.where(normalizedText.contains).length;
    if (tokenHits == 0 && !normalizedText.contains(normalizedQuery)) {
      return null;
    }

    final exactMatch = normalizedText.contains(normalizedQuery) ? 1.5 : 0.0;
    final titleHits = tokens
        .where((token) => _normalize(title).contains(token))
        .length;
    final score = (tokenHits * 1.0) + (titleHits * 0.25) + exactMatch;

    if (score <= 0) {
      return null;
    }

    return LocalAiSearchResult(
      sourceType: sourceType,
      title: title,
      excerpt: _excerpt(normalizedText, normalizedQuery),
      score: double.parse(score.toStringAsFixed(2)),
      metadata: Map<String, dynamic>.from(metadata),
    );
  }

  String _excerpt(String text, String query) {
    final index = text.indexOf(query.toLowerCase());
    if (index < 0) {
      return text.length <= 160 ? text : '${text.substring(0, 157)}...';
    }

    const window = 80;
    final start = max(0, index - window);
    final end = min(text.length, index + query.length + window);
    final excerpt = text.substring(start, end).trim();
    return start > 0 ? '...$excerpt...' : '$excerpt...';
  }
}

String jsonish(Object? value) {
  if (value == null) return '';
  if (value is String) return value;
  return value.toString();
}

String _normalize(String value) {
  return value.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
}

List<String> _tokens(String value) {
  return value
      .split(RegExp(r'[^a-z0-9]+'))
      .map((token) => token.trim())
      .where((token) => token.isNotEmpty)
      .toSet()
      .toList();
}
