import 'package:flutter_test/flutter_test.dart';

import 'package:building_management_app/features/resident_assistant/widgets/assistant_text.dart';

void main() {
  test('restores normal sentence spacing and punctuation', () {
    expect(
      normalizeAssistantText(
        'HiReza!Thereis1recentannouncementfortheSunsetTowerscommunity.HowcanIassistyoufurther?',
      ),
      'Hi Reza! There is 1 recent announcement for the Sunset Towers community. How can I assist you further?',
    );
    expect(normalizeAssistantText('Hello there. How are you?'), 'Hello there. How are you?');
  });

  test('preserves intentional multiline text', () {
    expect(
      normalizeAssistantText('First line\nSecond line\n\nThird line'),
      'First line\nSecond line\n\nThird line',
    );
  });

  test('preserves markdown formatting and punctuation', () {
    const markdown = '**Hello** there!\n\n- First item\n- Second item';
    expect(normalizeAssistantText(markdown), markdown);
    expect(normalizeAssistantText('Hello,world!Next'), 'Hello, world! Next');
  });

  test('does not alter URLs, emails, IDs, or numbers', () {
    const value = 'Visit https://example.com/a-b or email test@example.com. ID abc-123-xyz. 10:30.';
    expect(normalizeAssistantText(value), value);
  });

  test('does not alter Persian text', () {
    const value = 'سلام رضا! امروز چطور هستید؟';
    expect(normalizeAssistantText(value), value);
  });
}
