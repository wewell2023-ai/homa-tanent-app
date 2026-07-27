import 'package:flutter_test/flutter_test.dart';

import 'package:building_management_app/features/ai/local_ai/domain/mock_on_device_model_runtime.dart';
import 'package:building_management_app/features/ai/local_ai/domain/on_device_model_runtime.dart';
import 'package:building_management_app/features/ai/local_ai/domain/unavailable_on_device_model_runtime.dart';

void main() {
  test('mock runtime reports ready', () async {
    final runtime = MockOnDeviceModelRuntime();

    final status = await runtime.getStatus();

    expect(status.available, isTrue);
    expect(status.downloaded, isTrue);
    expect(status.ready, isTrue);
    expect(status.unsupported, isFalse);
    expect(status.runtimeName, 'mock');
  });

  test('unavailable runtime reports unsupported', () async {
    final runtime = UnavailableOnDeviceModelRuntime();

    final status = await runtime.getStatus();

    expect(status.available, isFalse);
    expect(status.ready, isFalse);
    expect(status.unsupported, isTrue);
    expect(status.runtimeName, 'none');
  });

  test('mock runtime generates only from provided excerpts', () async {
    final runtime = MockOnDeviceModelRuntime();
    final response = await runtime.generate(
      const OnDeviceModelRequest(
        prompt: 'What are the quiet hours?',
        systemPrompt: 'Answer only from excerpts.',
        contextExcerpts: ['Quiet hours start at 10pm.', 'Pool closes at 10pm.'],
        maxTokens: 128,
        temperature: 0.2,
      ),
    );

    expect(response.text, contains('Quiet hours start at 10pm.'));
    expect(response.text, contains('Pool closes at 10pm.'));
    expect(response.text, isNot(contains('What are the quiet hours?')));
    expect(response.confidence, greaterThan(0.0));
  });

  test('mock runtime handles empty context safely', () async {
    final runtime = MockOnDeviceModelRuntime();
    final response = await runtime.generate(
      const OnDeviceModelRequest(
        prompt: 'Anything?',
        systemPrompt: 'Answer only from excerpts.',
        contextExcerpts: [],
        maxTokens: 64,
        temperature: 0.2,
      ),
    );

    expect(response.text, isEmpty);
    expect(response.confidence, 0.0);
    expect(response.tokensUsed, 0);
  });
}
