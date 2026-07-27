import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../services/api/dio_provider.dart';
import '../../../services/uploads/file_upload_service.dart';

final residentAssistantServiceProvider = Provider<ResidentAssistantService>((ref) {
  return ResidentAssistantService(ref.watch(dioProvider));
});

final residentAssistantAttachmentServiceProvider =
    Provider<ResidentAssistantAttachmentService>((ref) {
  return ResidentAssistantAttachmentService(ref.watch(dioProvider));
});

class ResidentAssistantChatResponse {
  const ResidentAssistantChatResponse({
    required this.answer,
    required this.sources,
    required this.provider,
    required this.feature,
    this.documents = const [],
    this.attachments = const [],
    this.visionSummary,
    this.ocrText,
    this.vision = const {},
    this.visionMetadata = const [],
    this.sessionId,
    this.proposedAction,
    this.actionDraft,
    this.assistantMode,
    this.suggestedPrompts = const [],
    this.requestId,
    this.processingStatus,
    this.latencyMs,
    this.persistedMessageIds = const [],
    this.canRetry,
    this.canCancel,
  });

  final String answer;
  final List<Map<String, dynamic>> sources;
  final List<Map<String, dynamic>> documents;
  final String provider;
  final String feature;
  final List<Map<String, dynamic>> attachments;
  final String? visionSummary;
  final String? ocrText;
  final Map<String, dynamic> vision;
  final List<Map<String, dynamic>> visionMetadata;
  final String? sessionId;
  final ProposedAiAction? proposedAction;
  final ResidentAssistantActionDraft? actionDraft;
  final String? assistantMode;
  final List<String> suggestedPrompts;
  final String? requestId;
  final String? processingStatus;
  final int? latencyMs;
  final List<String> persistedMessageIds;
  final bool? canRetry;
  final bool? canCancel;

  factory ResidentAssistantChatResponse.fromJson(Map<String, dynamic> json) {
    final proposed = json['proposed_action'] as Map<String, dynamic>?;
    final draft = json['action_draft'] as Map<String, dynamic>?;
    return ResidentAssistantChatResponse(
      answer: json['answer'] as String? ?? '',
      sources: (json['sources'] as List<dynamic>? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      documents: (json['documents'] as List<dynamic>? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      attachments: (json['attachments'] as List<dynamic>? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      visionSummary: json['vision_summary'] as String?,
      ocrText: json['ocr_text'] as String?,
      vision: json['vision'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(json['vision'] as Map)
          : const {},
      visionMetadata: (json['vision_metadata'] as List<dynamic>? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      provider: json['provider'] as String? ?? '',
      feature: json['feature'] as String? ?? 'building_os',
      sessionId: json['session_id'] as String?,
      proposedAction: proposed != null ? ProposedAiAction.fromJson(proposed) : null,
      actionDraft: draft != null ? ResidentAssistantActionDraft.fromJson(draft) : null,
      assistantMode: json['assistant_mode'] as String?,
      suggestedPrompts: (json['suggested_prompts'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      requestId: json['request_id'] as String?,
      processingStatus: json['processing_status'] as String?,
      latencyMs: (json['latency_ms'] as num?)?.toInt(),
      persistedMessageIds: (json['persisted_message_ids'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      canRetry: json['can_retry'] as bool?,
      canCancel: json['can_cancel'] as bool?,
    );
  }
}

class ProposedAiAction {
  const ProposedAiAction({
    required this.id,
    required this.actionType,
    required this.status,
    this.summary,
    this.result,
    this.failureReason,
  });

  final String id;
  final String actionType;
  final String status;
  final String? summary;
  final Map<String, dynamic>? result;
  final String? failureReason;

  factory ProposedAiAction.fromJson(Map<String, dynamic> json) {
    return ProposedAiAction(
      id: json['id'] as String? ?? '',
      actionType: json['action_type'] as String? ?? '',
      status: json['status'] as String? ?? '',
      summary: json['summary'] as String?,
      result: json['result'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(json['result'] as Map)
          : null,
      failureReason: json['failure_reason'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'action_type': actionType,
      'status': status,
      if (summary != null) 'summary': summary,
      if (result != null) 'result': result,
      if (failureReason != null) 'failure_reason': failureReason,
    };
  }
}

class ResidentAssistantActionDraft {
  const ResidentAssistantActionDraft({
    required this.actionType,
    this.reservationType,
    this.requestType,
    this.operationType,
    this.entityType,
    this.entityId,
    required this.payload,
    required this.missingSlots,
    required this.confidence,
    required this.summary,
    required this.items,
    this.selectedItem,
    required this.displaySlots,
    required this.summaryLines,
    this.availability = const {},
    this.alternatives = const [],
    this.policyWarnings = const [],
    this.fees = const {},
    this.timeline = const [],
    required this.confirmationRequired,
    required this.status,
    this.question,
  });

  final String actionType;
  final String? reservationType;
  final String? requestType;
  final String? operationType;
  final String? entityType;
  final String? entityId;
  final Map<String, dynamic> payload;
  final List<String> missingSlots;
  final double confidence;
  final String summary;
  final List<Map<String, dynamic>> items;
  final Map<String, dynamic>? selectedItem;
  final List<Map<String, dynamic>> displaySlots;
  final List<String> summaryLines;
  final Map<String, dynamic> availability;
  final List<Map<String, dynamic>> alternatives;
  final List<String> policyWarnings;
  final Map<String, dynamic> fees;
  final List<Map<String, dynamic>> timeline;
  final bool confirmationRequired;
  final String status;
  final String? question;

  factory ResidentAssistantActionDraft.fromJson(Map<String, dynamic> json) {
    return ResidentAssistantActionDraft(
      actionType: json['action_type'] as String? ?? '',
      reservationType: json['reservation_type'] as String?,
      requestType: json['request_type'] as String?,
      operationType: json['operation_type'] as String?,
      entityType: json['entity_type'] as String?,
      entityId: json['entity_id'] as String?,
      payload: json['payload'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(json['payload'] as Map)
          : const {},
      items: (json['items'] as List<dynamic>? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      selectedItem: json['selected_item'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(json['selected_item'] as Map)
          : null,
      missingSlots: (json['missing_slots'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0,
      summary: json['summary'] as String? ?? '',
      displaySlots: (json['display_slots'] as List<dynamic>? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      summaryLines: (json['summary_lines'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      availability: json['availability'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(json['availability'] as Map)
          : const {},
      alternatives: (json['alternatives'] as List<dynamic>? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      policyWarnings: (json['policy_warnings'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      fees: json['fees'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(json['fees'] as Map)
          : const {},
      timeline: (json['timeline'] as List<dynamic>? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      confirmationRequired: json['confirmation_required'] as bool? ?? false,
      status: json['status'] as String? ?? 'collecting',
      question: json['question'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'action_type': actionType,
      if (reservationType != null) 'reservation_type': reservationType,
      if (requestType != null) 'request_type': requestType,
      if (operationType != null) 'operation_type': operationType,
      if (entityType != null) 'entity_type': entityType,
      if (entityId != null) 'entity_id': entityId,
      'payload': payload,
      'missing_slots': missingSlots,
      'confidence': confidence,
      'summary': summary,
      'items': items,
      if (selectedItem != null) 'selected_item': selectedItem,
      'display_slots': displaySlots,
      'summary_lines': summaryLines,
      'availability': availability,
      'alternatives': alternatives,
      'policy_warnings': policyWarnings,
      'fees': fees,
      'timeline': timeline,
      'confirmation_required': confirmationRequired,
      'status': status,
      if (question != null) 'question': question,
    };
  }
}

class ResidentAssistantConversationMessage {
  const ResidentAssistantConversationMessage({
    required this.id,
    required this.role,
    required this.content,
    this.assistantMode,
    this.provider,
    this.feature,
    this.actionDraft,
    this.proposedAction,
    this.sources = const [],
    this.documents = const [],
    this.attachments = const [],
    this.attachmentIds = const [],
    this.visionSummary,
    this.vision = const {},
    this.ocrText,
    this.visionMetadata = const [],
    this.metadata = const {},
    this.createdAt,
    this.clientMessageId,
  });

  final String id;
  final String role;
  final String content;
  final String? assistantMode;
  final String? provider;
  final String? feature;
  final ResidentAssistantActionDraft? actionDraft;
  final ProposedAiAction? proposedAction;
  final List<Map<String, dynamic>> sources;
  final List<Map<String, dynamic>> documents;
  final List<Map<String, dynamic>> attachments;
  final List<String> attachmentIds;
  final String? visionSummary;
  final Map<String, dynamic> vision;
  final String? ocrText;
  final List<Map<String, dynamic>> visionMetadata;
  final Map<String, dynamic> metadata;
  final DateTime? createdAt;
  final String? clientMessageId;

  factory ResidentAssistantConversationMessage.fromJson(Map<String, dynamic> json) {
    final metadata = json['metadata'] is Map<String, dynamic>
        ? Map<String, dynamic>.from(json['metadata'] as Map)
        : <String, dynamic>{};
    final actionDraft = json['action_draft'] is Map<String, dynamic>
        ? ResidentAssistantActionDraft.fromJson(
            Map<String, dynamic>.from(json['action_draft'] as Map),
          )
        : (metadata['action_draft'] is Map<String, dynamic>
            ? ResidentAssistantActionDraft.fromJson(
                Map<String, dynamic>.from(metadata['action_draft'] as Map),
              )
            : null);
    final proposedAction = json['proposed_action'] is Map<String, dynamic>
        ? ProposedAiAction.fromJson(
            Map<String, dynamic>.from(json['proposed_action'] as Map),
          )
        : (metadata['proposed_action'] is Map<String, dynamic>
            ? ProposedAiAction.fromJson(
                Map<String, dynamic>.from(metadata['proposed_action'] as Map),
              )
            : null);

    return ResidentAssistantConversationMessage(
      id: json['id'] as String? ?? '',
      role: json['role'] as String? ?? 'assistant',
      content: json['content'] as String? ?? '',
      assistantMode: json['assistant_mode']?.toString() ??
          metadata['assistant_mode']?.toString(),
      provider: json['provider']?.toString() ?? metadata['provider']?.toString(),
      feature: json['feature']?.toString() ?? metadata['feature']?.toString(),
      actionDraft: actionDraft,
      proposedAction: proposedAction,
      sources: (json['sources'] as List<dynamic>? ??
              metadata['sources'] as List<dynamic>? ??
              const [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      documents: (json['documents'] as List<dynamic>? ??
              metadata['documents'] as List<dynamic>? ??
              const [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      attachments: (json['attachments'] as List<dynamic>? ??
              metadata['attachments'] as List<dynamic>? ??
              const [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      attachmentIds: (json['attachment_ids'] as List<dynamic>? ??
              metadata['attachment_ids'] as List<dynamic>? ??
              const [])
          .map((e) => e.toString())
          .toList(),
      visionSummary: json['vision_summary']?.toString() ??
          metadata['vision_summary']?.toString(),
      vision: json['vision'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(json['vision'] as Map)
          : (metadata['vision'] is Map<String, dynamic>
              ? Map<String, dynamic>.from(metadata['vision'] as Map)
              : const {}),
      ocrText: json['ocr_text']?.toString() ?? metadata['ocr_text']?.toString(),
      visionMetadata: (json['vision_metadata'] as List<dynamic>? ??
              metadata['vision_metadata'] as List<dynamic>? ??
              const [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      metadata: metadata,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      clientMessageId: json['client_message_id']?.toString() ??
          metadata['client_message_id']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'role': role,
      'content': content,
      if (assistantMode != null) 'assistant_mode': assistantMode,
      if (provider != null) 'provider': provider,
      if (feature != null) 'feature': feature,
      if (actionDraft != null) 'action_draft': actionDraft!.toJson(),
      if (proposedAction != null) 'proposed_action': proposedAction!.toJson(),
      'sources': sources,
      'documents': documents,
      'attachments': attachments,
      'attachment_ids': attachmentIds,
      if (visionSummary != null) 'vision_summary': visionSummary,
      'vision': vision,
      if (ocrText != null) 'ocr_text': ocrText,
      'vision_metadata': visionMetadata,
      'metadata': metadata,
      if (clientMessageId != null) 'client_message_id': clientMessageId,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
    };
  }
}

class ResidentAssistantConversation {
  const ResidentAssistantConversation({
    required this.id,
    this.title,
    this.preview,
    this.lastMessage,
    this.lastMessageAt,
    this.pinned = false,
    this.archived = false,
    this.unreadCount,
    this.assistantMode,
    this.assistantType,
    this.summary,
    this.assistantState,
    this.messageCount,
    this.buildingId,
    this.organizationId,
    this.userId,
    this.createdAt,
    this.updatedAt,
    this.messages = const [],
  });

  final String id;
  final String? title;
  final String? preview;
  final ResidentAssistantConversationMessage? lastMessage;
  final DateTime? lastMessageAt;
  final bool pinned;
  final bool archived;
  final int? unreadCount;
  final String? assistantMode;
  final String? assistantType;
  final String? summary;
  final Map<String, dynamic>? assistantState;
  final int? messageCount;
  final String? buildingId;
  final String? organizationId;
  final int? userId;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final List<ResidentAssistantConversationMessage> messages;

  factory ResidentAssistantConversation.fromJson(Map<String, dynamic> json) {
    final lastMessage = json['last_message'] is Map<String, dynamic>
        ? ResidentAssistantConversationMessage.fromJson(
            Map<String, dynamic>.from(json['last_message'] as Map),
          )
        : null;
    final assistantState = json['assistant_state'] is Map<String, dynamic>
        ? Map<String, dynamic>.from(json['assistant_state'] as Map)
        : null;

    return ResidentAssistantConversation(
      id: json['id'] as String? ?? '',
      title: json['title'] as String?,
      preview: json['preview'] as String?,
      lastMessage: lastMessage,
      lastMessageAt: DateTime.tryParse(json['last_message_at']?.toString() ?? ''),
      pinned: json['pinned'] as bool? ?? false,
      archived: json['archived'] as bool? ?? false,
      unreadCount: json['unread_count'] as int?,
      assistantMode: json['assistant_mode'] as String?,
      assistantType: json['assistant_type'] as String?,
      summary: json['summary'] as String?,
      assistantState: assistantState,
      messageCount: json['message_count'] is num
          ? (json['message_count'] as num).toInt()
          : int.tryParse(json['message_count']?.toString() ?? ''),
      buildingId: json['building_id'] as String?,
      organizationId: json['organization_id'] as String?,
      userId: int.tryParse(json['user_id']?.toString() ?? ''),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
      messages: (json['messages'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((e) => ResidentAssistantConversationMessage.fromJson(
                Map<String, dynamic>.from(e),
              ))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      if (title != null) 'title': title,
      if (preview != null) 'preview': preview,
      if (lastMessage != null) 'last_message': lastMessage!.toJson(),
      if (lastMessageAt != null) 'last_message_at': lastMessageAt!.toIso8601String(),
      'pinned': pinned,
      'archived': archived,
      if (unreadCount != null) 'unread_count': unreadCount,
      if (assistantMode != null) 'assistant_mode': assistantMode,
      if (assistantType != null) 'assistant_type': assistantType,
      if (summary != null) 'summary': summary,
      if (assistantState != null) 'assistant_state': assistantState,
      if (messageCount != null) 'message_count': messageCount,
      if (buildingId != null) 'building_id': buildingId,
      if (organizationId != null) 'organization_id': organizationId,
      if (userId != null) 'user_id': userId,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
      'messages': messages.map((e) => e.toJson()).toList(),
    };
  }
}

class ResidentAssistantConversationCacheSnapshot {
  const ResidentAssistantConversationCacheSnapshot({
    required this.conversations,
    required this.lastSessionId,
    this.session,
  });

  final List<ResidentAssistantConversation> conversations;
  final String? lastSessionId;
  final ResidentAssistantConversation? session;
}

class ResidentAssistantService {
  ResidentAssistantService(this._dio);

  final Dio _dio;

  Future<ResidentAssistantChatResponse> chat(
    String message, {
    String? sessionId,
    String? clientMessageId,
    List<Map<String, dynamic>> attachments = const [],
  }) async {
    final data = <String, dynamic>{
      'message': message,
    };
    if (sessionId != null) {
      data['session_id'] = sessionId;
    }
    if (clientMessageId != null && clientMessageId.isNotEmpty) {
      data['client_message_id'] = clientMessageId;
    }
    if (attachments.isNotEmpty) {
      data['attachments'] = attachments;
    }

    final response = await _dio.post<Map<String, dynamic>>(
      '/building-os/chat',
      data: data,
    );

    return ResidentAssistantChatResponse.fromJson(
      response.data ?? const {},
    );
  }

  Future<List<ResidentAssistantConversation>> listConversations({
    String? search,
    int perPage = 20,
  }) async {
    final queryParameters = <String, dynamic>{
      'per_page': perPage,
    };
    if (search != null && search.trim().isNotEmpty) {
      queryParameters['search'] = search.trim();
    }

    final response = await _dio.get<Map<String, dynamic>>(
      '/building-os/conversations',
      queryParameters: queryParameters,
    );

    final data = response.data?['data'];
    if (data is! List) {
      return const [];
    }

    return data
        .whereType<Map>()
        .map(
          (item) => ResidentAssistantConversation.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList();
  }

  Future<ResidentAssistantConversation> getConversation(String id) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/building-os/conversations/$id',
    );
    final data = response.data?['data'];
    if (data is! Map<String, dynamic>) {
      throw StateError('Conversation not found');
    }

    return ResidentAssistantConversation.fromJson(Map<String, dynamic>.from(data));
  }

  Future<ResidentAssistantConversation> updateConversation(
    String id, {
    String? title,
    bool? pinned,
    bool? archived,
  }) async {
    final data = <String, dynamic>{};
    if (title != null) {
      data['title'] = title;
    }
    if (pinned != null) {
      data['pinned'] = pinned;
    }
    if (archived != null) {
      data['archived'] = archived;
    }

    final response = await _dio.patch<Map<String, dynamic>>(
      '/building-os/conversations/$id',
      data: data,
    );
    final payload = response.data?['data'];
    if (payload is! Map<String, dynamic>) {
      throw StateError('Conversation update failed');
    }

    return ResidentAssistantConversation.fromJson(Map<String, dynamic>.from(payload));
  }

  Future<void> deleteConversation(String id) async {
    await _dio.delete<void>('/building-os/conversations/$id');
  }
}

class ResidentAssistantUploadedAttachment {
  const ResidentAssistantUploadedAttachment({
    required this.id,
    required this.originalName,
    required this.mimeType,
    this.downloadUrl,
    this.metadata = const {},
  });

  final String id;
  final String originalName;
  final String mimeType;
  final String? downloadUrl;
  final Map<String, dynamic> metadata;

  factory ResidentAssistantUploadedAttachment.fromJson(Map<String, dynamic> json) {
    return ResidentAssistantUploadedAttachment(
      id: json['id'] as String? ?? '',
      originalName: json['original_name'] as String? ?? 'Attachment',
      mimeType: json['mime_type'] as String? ?? 'application/octet-stream',
      downloadUrl: json['download_url'] as String?,
      metadata: json['metadata'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(json['metadata'] as Map)
          : const {},
    );
  }
}

class ResidentAssistantAttachmentService {
  ResidentAssistantAttachmentService(this._dio);

  final Dio _dio;

  Future<ResidentAssistantUploadedAttachment> uploadXFile(
    XFile file, {
    String visibility = 'resident',
    String category = 'conversation',
    void Function(int sent, int total)? onSendProgress,
    CancelToken? cancelToken,
  }) async {
    final uploaded = await FileUploadService(_dio).uploadXFile(
      file,
      category: category,
      visibility: visibility,
      onSendProgress: onSendProgress,
      cancelToken: cancelToken,
    );
    return ResidentAssistantUploadedAttachment(
      id: uploaded.id,
      originalName: uploaded.originalName,
      mimeType: uploaded.mimeType,
      downloadUrl: uploaded.renderUrl,
    );
  }
}
