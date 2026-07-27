import 'package:flutter/cupertino.dart';

import '../../../design_system/design_system.dart';

/// Compact presentation of assistant citations. API payloads remain unchanged;
/// only human-readable fields are selected for display.
class AssistantSourcesFooter extends StatelessWidget {
  const AssistantSourcesFooter({
    super.key,
    this.sources = const [],
    this.documents = const [],
  });

  final List<Map<String, dynamic>> sources;
  final List<Map<String, dynamic>> documents;

  List<_SourceItem> get _items => [
    ...sources.map(_SourceItem.fromJson),
    ...documents.map(_SourceItem.fromJson),
  ].whereType<_SourceItem>().toList();

  @override
  Widget build(BuildContext context) {
    final items = _items;
    if (items.isEmpty) return const SizedBox.shrink();

    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: () => showCupertinoModalPopup<void>(
        context: context,
        builder: (_) => _SourcesSheet(items: items),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('📎', style: TextStyle(fontSize: 14)),
          const SizedBox(width: 6),
          Text(
            'Sources',
            style: AppTypography.caption.copyWith(
              color: const Color(0xFF475569),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 4),
          const Icon(
            CupertinoIcons.chevron_right,
            size: 12,
            color: Color(0xFF64748B),
          ),
        ],
      ),
    );
  }
}

class _SourcesSheet extends StatelessWidget {
  const _SourcesSheet({required this.items});

  final List<_SourceItem> items;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        decoration: const BoxDecoration(
          color: CupertinoColors.systemBackground,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: CupertinoColors.systemGrey3,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Sources',
              style: AppTypography.title.copyWith(
                color: const Color(0xFF0F172A),
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            ...items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _SourceRow(item: item),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SourceRow extends StatelessWidget {
  const _SourceRow({required this.item});

  final _SourceItem item;

  @override
  Widget build(BuildContext context) {
    final details = [
      item.category,
      item.date,
    ].where((value) => value != null && value.isNotEmpty).join('  •  ');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.title,
            style: AppTypography.body.copyWith(
              color: const Color(0xFF0F172A),
              fontWeight: FontWeight.w700,
            ),
          ),
          if (details.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              details,
              style: AppTypography.caption.copyWith(
                color: const Color(0xFF64748B),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SourceItem {
  const _SourceItem({required this.title, this.category, this.date});

  final String title;
  final String? category;
  final String? date;

  static _SourceItem? fromJson(Map<String, dynamic> json) {
    if (json['used'] == false || json['is_used'] == false) return null;

    final nested = [
      json['document'],
      json['announcement'],
      json['policy'],
      json['maintenance_record'],
      json['package'],
      json['reservation'],
    ].whereType<Map>().firstOrNull;
    final sample = json['sample'] is List
        ? (json['sample'] as List).whereType<Map>().firstOrNull
        : null;
    final value = {
      ...json,
      if (sample != null) ...Map<String, dynamic>.from(sample),
      if (nested != null) ...Map<String, dynamic>.from(nested),
    };
    final title = _firstText(value, const [
      'title',
      'name',
      'subject',
      'label',
      'document_title',
      'announcement_title',
    ]);
    if (title == null) return null;

    return _SourceItem(
      title: title,
      // `category` is often an internal source type (for example
      // "community" or "document"). Only use explicitly display-oriented
      // category fields.
      category: _firstText(value, const [
        'category_name',
        'category_label',
        'display_category',
      ]),
      date: _firstText(value, const [
        'date',
        'published_at',
        'created_at',
        'updated_at',
      ]),
    );
  }
}

String? _firstText(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key]?.toString().trim();
    if (value != null && value.isNotEmpty) return value;
  }
  return null;
}
