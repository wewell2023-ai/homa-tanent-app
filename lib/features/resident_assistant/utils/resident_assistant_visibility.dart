bool isStaffAssetIntelligenceSource(Map<String, dynamic> source) {
  final type = source['type']?.toString().toLowerCase() ?? '';
  return type == 'asset' ||
      type == 'assets' ||
      type == 'inspection' ||
      type == 'inspections' ||
      type == 'compliance' ||
      type == 'contractor' ||
      type == 'contractors' ||
      type == 'inventory' ||
      source.containsKey('health_score');
}

List<Map<String, dynamic>> filterResidentAssistantSources(
  List<Map<String, dynamic>> sources,
) {
  return sources
      .where((source) => !isStaffAssetIntelligenceSource(source))
      .toList();
}

bool isAssetIntelligencePrompt(String prompt) {
  final normalized = prompt.toLowerCase();
  return normalized.contains('need attention') ||
      normalized.contains('critical asset') ||
      normalized.contains('asset') ||
      normalized.contains('assets') ||
      normalized.contains('asset health') ||
      normalized.contains('unhealthy') ||
      normalized.contains('inspection') ||
      normalized.contains('inspections') ||
      normalized.contains('compliance') ||
      normalized.contains('contractor') ||
      normalized.contains('contractors') ||
      normalized.contains('inventory') ||
      normalized.contains('stock') ||
      normalized.contains('parts') ||
      (normalized.contains('warrant') && normalized.contains('expir')) ||
      (normalized.contains('missed') &&
          (normalized.contains('pm') || normalized.contains('preventive'))) ||
      (normalized.contains('failed') && normalized.contains('inspection')) ||
      (normalized.contains('why is') && normalized.contains('unhealthy')) ||
      (normalized.contains('explain') && normalized.contains('health'));
}

List<String> filterResidentSuggestedPrompts(List<String> prompts) {
  return prompts.where((prompt) => !isAssetIntelligencePrompt(prompt)).toList();
}
