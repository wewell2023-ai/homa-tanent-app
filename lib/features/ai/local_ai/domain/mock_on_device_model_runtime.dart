import 'on_device_model_runtime.dart';

class MockOnDeviceModelRuntime implements OnDeviceModelRuntime {
  MockOnDeviceModelRuntime({
    this.available = true,
    this.downloaded = true,
    this.modelName = 'mock-source-grounded-model-v1',
    this.runtimeName = 'mock',
    this.simulatedLatency = Duration.zero,
    this.forceEmptyOutput = false,
  });

  final bool available;
  final bool downloaded;
  final String modelName;
  final String runtimeName;
  final Duration simulatedLatency;
  final bool forceEmptyOutput;
  bool _warmingUp = false;
  bool _cancelled = false;

  @override
  Future<OnDeviceModelStatus> getStatus() async {
    return OnDeviceModelStatus(
      available: available,
      downloaded: downloaded,
      warmingUp: _warmingUp,
      ready: available && downloaded && !_warmingUp && !_cancelled,
      unsupported: !available,
      reason: available
          ? 'Mock runtime is ready.'
          : 'Mock runtime is unavailable.',
      modelName: modelName,
      runtimeName: runtimeName,
      metadata: const {'kind': 'mock'},
    );
  }

  @override
  Future<OnDeviceModelResponse> generate(OnDeviceModelRequest request) async {
    final status = await getStatus();
    if (!status.ready) {
      throw StateError(status.reason);
    }

    if (simulatedLatency > Duration.zero) {
      await Future<void>.delayed(simulatedLatency);
    }

    if (_cancelled) {
      throw StateError('Mock runtime generation was cancelled.');
    }

    final excerpts = _uniqueExcerpts(request.contextExcerpts);
    final text = forceEmptyOutput || excerpts.isEmpty
        ? ''
        : 'Based on local building information: ${_composeExcerptText(excerpts)}';

    return OnDeviceModelResponse(
      text: text,
      confidence: text.isEmpty ? 0.0 : _confidenceFor(excerpts.length),
      tokensUsed: text.isEmpty ? 0 : _estimateTokens(text),
      latencyMs: simulatedLatency.inMilliseconds,
      modelName: modelName,
      runtimeName: runtimeName,
      metadata: {
        'kind': 'mock',
        'prompt_preview': request.prompt.length > 120
            ? request.prompt.substring(0, 120)
            : request.prompt,
        'system_prompt_preview': request.systemPrompt.length > 120
            ? request.systemPrompt.substring(0, 120)
            : request.systemPrompt,
        'context_count': excerpts.length,
        'deterministic_seed': modelName.hashCode ^ runtimeName.hashCode,
      },
    );
  }

  @override
  Future<void> warmUp() async {
    if (!available || !downloaded) return;
    _warmingUp = true;
    if (simulatedLatency > Duration.zero) {
      await Future<void>.delayed(simulatedLatency);
    }
    _warmingUp = false;
  }

  @override
  Future<void> cancel() async {
    _cancelled = true;
    _warmingUp = false;
  }

  List<String> _uniqueExcerpts(List<String> excerpts) {
    return excerpts
        .map((excerpt) => excerpt.trim())
        .where((excerpt) => excerpt.isNotEmpty)
        .toSet()
        .take(3)
        .toList();
  }

  String _composeExcerptText(List<String> excerpts) {
    return excerpts.join(' ');
  }

  double _confidenceFor(int excerptCount) {
    return (0.65 + (excerptCount * 0.1)).clamp(0.0, 0.98);
  }

  int _estimateTokens(String text) {
    return text.split(RegExp(r'\s+')).where((token) => token.isNotEmpty).length;
  }
}
