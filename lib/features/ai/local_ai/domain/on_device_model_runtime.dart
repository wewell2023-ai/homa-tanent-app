import 'dart:convert';

class OnDeviceModelRequest {
  const OnDeviceModelRequest({
    required this.prompt,
    required this.systemPrompt,
    required this.contextExcerpts,
    required this.maxTokens,
    required this.temperature,
    this.metadata = const {},
  });

  final String prompt;
  final String systemPrompt;
  final List<String> contextExcerpts;
  final int maxTokens;
  final double temperature;
  final Map<String, dynamic> metadata;

  factory OnDeviceModelRequest.fromJson(Map<String, dynamic> json) {
    return OnDeviceModelRequest(
      prompt: json['prompt']?.toString() ?? '',
      systemPrompt: json['system_prompt']?.toString() ?? '',
      contextExcerpts: (json['context_excerpts'] as List<dynamic>? ?? [])
          .map((item) => item.toString())
          .toList(),
      maxTokens: json['max_tokens'] as int? ?? 0,
      temperature: (json['temperature'] as num?)?.toDouble() ?? 0,
      metadata: _mapOf(json['metadata']),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'prompt': prompt,
      'system_prompt': systemPrompt,
      'context_excerpts': contextExcerpts,
      'max_tokens': maxTokens,
      'temperature': temperature,
      'metadata': metadata,
    };
  }
}

class OnDeviceModelResponse {
  const OnDeviceModelResponse({
    required this.text,
    required this.confidence,
    required this.modelName,
    required this.runtimeName,
    this.tokensUsed,
    this.latencyMs,
    this.metadata = const {},
  });

  final String text;
  final double confidence;
  final int? tokensUsed;
  final int? latencyMs;
  final String modelName;
  final String runtimeName;
  final Map<String, dynamic> metadata;

  factory OnDeviceModelResponse.fromJson(Map<String, dynamic> json) {
    return OnDeviceModelResponse(
      text: json['text']?.toString() ?? '',
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0,
      tokensUsed: json['tokens_used'] as int?,
      latencyMs: json['latency_ms'] as int?,
      modelName: json['model_name']?.toString() ?? '',
      runtimeName: json['runtime_name']?.toString() ?? '',
      metadata: _mapOf(json['metadata']),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'text': text,
      'confidence': confidence,
      'tokens_used': tokensUsed,
      'latency_ms': latencyMs,
      'model_name': modelName,
      'runtime_name': runtimeName,
      'metadata': metadata,
    };
  }
}

class OnDeviceModelStatus {
  const OnDeviceModelStatus({
    required this.available,
    required this.downloaded,
    required this.warmingUp,
    required this.ready,
    required this.unsupported,
    required this.reason,
    required this.modelName,
    required this.runtimeName,
    this.metadata = const {},
  });

  final bool available;
  final bool downloaded;
  final bool warmingUp;
  final bool ready;
  final bool unsupported;
  final String reason;
  final String modelName;
  final String runtimeName;
  final Map<String, dynamic> metadata;

  factory OnDeviceModelStatus.fromJson(Map<String, dynamic> json) {
    return OnDeviceModelStatus(
      available: json['available'] as bool? ?? false,
      downloaded: json['downloaded'] as bool? ?? false,
      warmingUp: json['warming_up'] as bool? ?? false,
      ready: json['ready'] as bool? ?? false,
      unsupported: json['unsupported'] as bool? ?? false,
      reason: json['reason']?.toString() ?? '',
      modelName: json['model_name']?.toString() ?? '',
      runtimeName: json['runtime_name']?.toString() ?? '',
      metadata: _mapOf(json['metadata']),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'available': available,
      'downloaded': downloaded,
      'warming_up': warmingUp,
      'ready': ready,
      'unsupported': unsupported,
      'reason': reason,
      'model_name': modelName,
      'runtime_name': runtimeName,
      'metadata': metadata,
    };
  }
}

abstract class OnDeviceModelRuntime {
  Future<OnDeviceModelStatus> getStatus();

  Future<OnDeviceModelResponse> generate(OnDeviceModelRequest request);

  Future<void> warmUp();

  Future<void> cancel();
}

Map<String, dynamic> _mapOf(dynamic value) {
  if (value is Map<String, dynamic>) {
    return Map<String, dynamic>.from(value);
  }
  if (value is Map) {
    return Map<String, dynamic>.from(value);
  }
  return <String, dynamic>{};
}

String encodeOnDeviceModelRequest(OnDeviceModelRequest request) =>
    jsonEncode(request.toJson());

OnDeviceModelRequest decodeOnDeviceModelRequest(String value) =>
    OnDeviceModelRequest.fromJson(jsonDecode(value) as Map<String, dynamic>);
