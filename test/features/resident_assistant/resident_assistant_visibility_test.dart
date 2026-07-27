import 'package:flutter_test/flutter_test.dart';

import 'package:building_management_app/features/resident_assistant/utils/resident_assistant_visibility.dart';

void main() {
  group('filterResidentAssistantSources', () {
    test('removes asset intelligence sources with health_score', () {
      final sources = [
        {'type': 'maintenance', 'count': 2},
        {'type': 'asset', 'asset_id': 'a1', 'health_score': 24},
      ];

      final filtered = filterResidentAssistantSources(sources);

      expect(filtered, [
        {'type': 'maintenance', 'count': 2},
      ]);
    });
  });

  group('filterResidentSuggestedPrompts', () {
    test('removes asset intelligence prompts', () {
      final prompts = [
        'Which assets need attention?',
        'What are the pool hours?',
        'Show critical assets',
        'Any inspections scheduled?',
        'Which contractors are expiring?',
        'Show inventory value',
      ];

      final filtered = filterResidentSuggestedPrompts(prompts);

      expect(filtered, ['What are the pool hours?']);
    });
  });
}
