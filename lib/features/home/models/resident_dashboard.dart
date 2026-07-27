class ResidentDashboard {
  const ResidentDashboard({
    required this.buildingId,
    required this.generatedAt,
    required this.metrics,
    required this.sections,
    required this.actionCenter,
    required this.recentActivity,
  });

  final String buildingId;
  final String? generatedAt;
  final ResidentDashboardMetrics metrics;
  final ResidentDashboardSections sections;
  final List<DashboardAction> actionCenter;
  final List<DashboardActivity> recentActivity;

  factory ResidentDashboard.fromJson(Map<String, dynamic> json) {
    return ResidentDashboard(
      buildingId: json['building_id']?.toString() ?? '',
      generatedAt: json['generated_at'] as String?,
      metrics: ResidentDashboardMetrics.fromJson(
        json['metrics'] as Map<String, dynamic>? ?? const {},
      ),
      sections: ResidentDashboardSections.fromJson(
        json['sections'] as Map<String, dynamic>? ?? const {},
      ),
      actionCenter: (json['action_center'] as List<dynamic>? ?? [])
          .map((e) => DashboardAction.fromJson(e as Map<String, dynamic>))
          .toList(),
      recentActivity: (json['recent_activity'] as List<dynamic>? ?? [])
          .map((e) => DashboardActivity.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class ResidentDashboardMetrics {
  const ResidentDashboardMetrics({
    this.unreadNotifications = 0,
    this.openMaintenanceRequests = 0,
    this.openConversations = 0,
    this.announcements = 0,
    this.verificationsNeedingAction = 0,
    this.openInvoices = 0,
  });

  final int unreadNotifications;
  final int openMaintenanceRequests;
  final int openConversations;
  final int announcements;
  final int verificationsNeedingAction;
  final int openInvoices;

  factory ResidentDashboardMetrics.fromJson(Map<String, dynamic> json) {
    return ResidentDashboardMetrics(
      unreadNotifications: json['unread_notifications'] as int? ?? 0,
      openMaintenanceRequests: json['open_maintenance_requests'] as int? ?? 0,
      openConversations: json['open_conversations'] as int? ?? 0,
      announcements: json['announcements'] as int? ?? 0,
      verificationsNeedingAction:
          json['verifications_needing_action'] as int? ?? 0,
      openInvoices: json['open_invoices'] as int? ?? 0,
    );
  }
}

class ResidentDashboardSections {
  const ResidentDashboardSections({
    required this.myHome,
    required this.myRequests,
    required this.messages,
    required this.announcements,
    required this.upcomingMaintenance,
    required this.documentsVerification,
    required this.billingSummary,
  });

  final DashboardSection myHome;
  final DashboardSection myRequests;
  final DashboardSection messages;
  final DashboardSection announcements;
  final DashboardSection upcomingMaintenance;
  final DashboardSection documentsVerification;
  final BillingDashboardSection billingSummary;

  factory ResidentDashboardSections.fromJson(Map<String, dynamic> json) {
    return ResidentDashboardSections(
      myHome: DashboardSection.fromJson(
        json['my_home'] as Map<String, dynamic>? ?? const {},
      ),
      myRequests: DashboardSection.fromJson(
        json['my_requests'] as Map<String, dynamic>? ?? const {},
      ),
      messages: DashboardSection.fromJson(
        json['messages'] as Map<String, dynamic>? ?? const {},
      ),
      announcements: DashboardSection.fromJson(
        json['announcements'] as Map<String, dynamic>? ?? const {},
      ),
      upcomingMaintenance: DashboardSection.fromJson(
        json['upcoming_maintenance'] as Map<String, dynamic>? ?? const {},
      ),
      documentsVerification: DashboardSection.fromJson(
        json['documents_verification'] as Map<String, dynamic>? ?? const {},
      ),
      billingSummary: BillingDashboardSection.fromJson(
        json['billing_summary'] as Map<String, dynamic>? ?? const {},
      ),
    );
  }
}

class DashboardSection {
  const DashboardSection({
    this.count = 0,
    this.deepLink = '',
    this.preview = const [],
    this.needsActionCount = 0,
  });

  final int count;
  final String deepLink;
  final List<DashboardPreviewRow> preview;
  final int needsActionCount;

  factory DashboardSection.fromJson(Map<String, dynamic> json) {
    return DashboardSection(
      count: json['count'] as int? ?? 0,
      deepLink: json['deep_link'] as String? ?? '',
      needsActionCount: json['needs_action_count'] as int? ?? 0,
      preview: (json['preview'] as List<dynamic>? ?? [])
          .map((e) => DashboardPreviewRow.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class BillingDashboardSection extends DashboardSection {
  const BillingDashboardSection({
    super.count,
    super.deepLink,
    super.preview,
    this.summary = const {},
  });

  final Map<String, dynamic> summary;

  factory BillingDashboardSection.fromJson(Map<String, dynamic> json) {
    return BillingDashboardSection(
      count: json['count'] as int? ?? 0,
      deepLink: json['deep_link'] as String? ?? '',
      preview: (json['preview'] as List<dynamic>? ?? [])
          .map((e) => DashboardPreviewRow.fromJson(e as Map<String, dynamic>))
          .toList(),
      summary: json['summary'] as Map<String, dynamic>? ?? const {},
    );
  }

  double get outstandingBalance =>
      (summary['outstanding_balance'] as num?)?.toDouble() ?? 0;

  String get currency => summary['currency'] as String? ?? 'USD';
}

class DashboardPreviewRow {
  const DashboardPreviewRow({
    required this.id,
    required this.title,
    this.subtitle,
    this.status,
    this.occurredAt,
    this.deepLink = '',
    this.pinned = false,
    this.startsAt,
    this.expiresAt,
    this.type,
    this.source,
  });

  final String id;
  final String title;
  final String? subtitle;
  final String? status;
  final String? occurredAt;
  final String deepLink;
  final bool pinned;
  final String? startsAt;
  final String? expiresAt;
  final String? type;
  final String? source;

  factory DashboardPreviewRow.fromJson(Map<String, dynamic> json) {
    return DashboardPreviewRow(
      id: json['id']?.toString() ?? '',
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String?,
      status: json['status'] as String?,
      occurredAt: json['occurred_at'] as String?,
      deepLink: json['deep_link'] as String? ?? '',
      pinned: json['pinned'] as bool? ?? false,
      startsAt: json['starts_at'] as String?,
      expiresAt: json['expires_at'] as String?,
      type: json['type'] as String?,
      source: json['source'] as String?,
    );
  }
}

class DashboardAction {
  const DashboardAction({
    required this.id,
    required this.type,
    required this.title,
    this.subtitle,
    this.deepLink = '',
    this.priority = 'normal',
    this.occurredAt,
  });

  final String id;
  final String type;
  final String title;
  final String? subtitle;
  final String deepLink;
  final String priority;
  final String? occurredAt;

  factory DashboardAction.fromJson(Map<String, dynamic> json) {
    return DashboardAction(
      id: json['id']?.toString() ?? '',
      type: json['type'] as String? ?? '',
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String?,
      deepLink: json['deep_link'] as String? ?? '',
      priority: json['priority'] as String? ?? 'normal',
      occurredAt: json['occurred_at'] as String?,
    );
  }
}

class DashboardActivity {
  const DashboardActivity({
    required this.id,
    required this.source,
    required this.title,
    this.subtitle,
    this.occurredAt,
    this.deepLink = '',
  });

  final String id;
  final String source;
  final String title;
  final String? subtitle;
  final String? occurredAt;
  final String deepLink;

  factory DashboardActivity.fromJson(Map<String, dynamic> json) {
    return DashboardActivity(
      id: json['id']?.toString() ?? '',
      source: json['source'] as String? ?? '',
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String?,
      occurredAt: json['occurred_at'] as String?,
      deepLink: json['deep_link'] as String? ?? '',
    );
  }
}
