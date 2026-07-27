import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/api_resilience.dart';
import '../../../design_system/design_system.dart';
import '../../../widgets/authenticated_document_image.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../../notifications/screens/resource_unavailable_screen.dart';
import '../models/maintenance_request.dart';
import '../providers/maintenance_provider.dart';
import '../services/maintenance_service.dart';

class MaintenanceDetailScreen extends ConsumerStatefulWidget {
  const MaintenanceDetailScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<MaintenanceDetailScreen> createState() =>
      _MaintenanceDetailScreenState();
}

class _MaintenanceDetailScreenState
    extends ConsumerState<MaintenanceDetailScreen> {
  final _commentController = TextEditingController();
  final _picker = ImagePicker();
  bool _isSending = false;
  String? _composeError;
  XFile? _pendingPhoto;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final asyncRequest = ref.watch(maintenanceDetailProvider(widget.requestId));

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('Request')),
      child: SafeArea(
        child: asyncRequest.when(
          loading: () =>
              const LoadingIndicator(variant: LoadingVariant.skeletonPage),
          error: (error, _) {
            final apiError = apiErrorFrom(error);
            if (apiError.isNotFound || apiError.isForbidden) {
              return const ResourceUnavailableScreen(
                reason: 'maintenance_not_found',
              );
            }
            return ErrorState(
              message: apiError.message,
              onRetry: () =>
                  ref.invalidate(maintenanceDetailProvider(widget.requestId)),
            );
          },
          data: (request) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _RequestHeader(request: request),
              const SizedBox(height: 24),
              _StatusTimeline(request: request),
              const SizedBox(height: 20),
              _MaintenanceImpactPanel(request: request),
              const SizedBox(height: 20),
              _ActivityFeed(events: _residentVisibleEvents(request)),
              const SizedBox(height: 20),
              _ConversationSection(
                request: request,
                controller: _commentController,
                pendingPhoto: _pendingPhoto,
                isSending: _isSending,
                error: _composeError,
                onPickPhoto: _pickPhoto,
                onClearPhoto: () => setState(() => _pendingPhoto = null),
                onSend: () => _sendComment(request),
              ),
              const SizedBox(height: 20),
              _RequestContext(request: request),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickPhoto() async {
    final result = await showCupertinoModalPopup<String?>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('Add photo'),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(context, 'camera'),
            child: const Text('Take photo'),
          ),
          CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(context, 'gallery'),
            child: const Text('Choose from library'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ),
    );

    if (result == null) return;
    final photo = await _picker.pickImage(
      source: result == 'camera' ? ImageSource.camera : ImageSource.gallery,
      imageQuality: 82,
      maxWidth: 1800,
    );
    if (photo != null) {
      setState(() {
        _pendingPhoto = photo;
        _composeError = null;
      });
    }
  }

  Future<void> _sendComment(MaintenanceRequest request) async {
    final message = _commentController.text.trim();
    if (message.isEmpty && _pendingPhoto == null) {
      setState(() => _composeError = 'Add a comment or photo first.');
      return;
    }

    setState(() {
      _isSending = true;
      _composeError = null;
    });

    try {
      final service = ref.read(maintenanceServiceProvider);
      final attachments = <Map<String, dynamic>>[];
      final photo = _pendingPhoto;
      if (photo != null) {
        attachments.add(await service.uploadAttachment(photo));
      }
      await service.addComment(
        id: request.id,
        message: message,
        attachments: attachments,
      );
      _commentController.clear();
      setState(() => _pendingPhoto = null);
      ref.invalidate(maintenanceDetailProvider(widget.requestId));
      ref.invalidate(myMaintenanceRequestsProvider);
    } catch (_) {
      setState(() => _composeError = 'Could not send your update. Try again.');
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }
}

class _RequestHeader extends StatelessWidget {
  const _RequestHeader({required this.request});

  final MaintenanceRequest request;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            request.title,
            style: AppTypography.headline.copyWith(fontSize: 22),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              _Pill(label: _label(request.category), icon: CupertinoIcons.tag),
              _Pill(
                label: '${_label(request.priority)} priority',
                icon: CupertinoIcons.flag,
              ),
              _Pill(
                label: _statusLabel(request),
                icon: CupertinoIcons.checkmark_circle,
                highlighted: true,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            request.description,
            style: AppTypography.body.copyWith(color: AppColors.textPrimary),
          ),
          if (request.unitNumber != null) ...[
            const SizedBox(height: 12),
            Text(
              'Unit ${request.unitNumber}',
              style: AppTypography.bodySm.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusTimeline extends StatelessWidget {
  const _StatusTimeline({required this.request});

  final MaintenanceRequest request;

  @override
  Widget build(BuildContext context) {
    final currentIndex = _currentLifecycleIndex(request);
    const steps = [
      _LifecycleStep('Submitted', CupertinoIcons.paperplane),
      _LifecycleStep('Under Review', CupertinoIcons.eye),
      _LifecycleStep('Work Order Created', CupertinoIcons.doc_checkmark),
      _LifecycleStep('Scheduled', CupertinoIcons.calendar),
      _LifecycleStep('In Progress', CupertinoIcons.wrench),
      _LifecycleStep('Completed', CupertinoIcons.checkmark_seal),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle('Request lifecycle'),
        const SizedBox(height: 12),
        _Card(
          child: Column(
            children: [
              for (var i = 0; i < steps.length; i++)
                _LifecycleRow(
                  step: steps[i],
                  completed: i < currentIndex,
                  current: i == currentIndex,
                  isLast: i == steps.length - 1,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ActivityFeed extends StatelessWidget {
  const _ActivityFeed({required this.events});

  final List<MaintenanceEvent> events;

  @override
  Widget build(BuildContext context) {
    final sorted = [...events]
      ..sort((a, b) => (a.createdAt ?? '').compareTo(b.createdAt ?? ''));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle('Activity feed'),
        const SizedBox(height: 12),
        _Card(
          child: sorted.isEmpty
              ? Text(
                  'Updates from your building team will appear here.',
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.textSecondary,
                  ),
                )
              : Column(
                  children: [
                    for (var i = 0; i < sorted.length; i++)
                      _EventRow(
                        event: sorted[i],
                        isLast: i == sorted.length - 1,
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _ConversationSection extends StatelessWidget {
  const _ConversationSection({
    required this.request,
    required this.controller,
    required this.pendingPhoto,
    required this.isSending,
    required this.error,
    required this.onPickPhoto,
    required this.onClearPhoto,
    required this.onSend,
  });

  final MaintenanceRequest request;
  final TextEditingController controller;
  final XFile? pendingPhoto;
  final bool isSending;
  final String? error;
  final VoidCallback onPickPhoto;
  final VoidCallback onClearPhoto;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final comments =
        request.events
            .where(
              (event) =>
                  event.type == 'resident_comment' ||
                  event.type == 'staff_reply' ||
                  event.type == 'resident_photo_added' ||
                  event.type == 'staff_photo_added',
            )
            .toList()
          ..sort((a, b) => (a.createdAt ?? '').compareTo(b.createdAt ?? ''));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle('Conversation'),
        const SizedBox(height: 12),
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (comments.isEmpty)
                Text(
                  'Ask a question or add an update for your building team.',
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.textSecondary,
                  ),
                )
              else
                for (final event in comments) _ChatBubble(event: event),
              const SizedBox(height: 12),
              CupertinoTextField(
                controller: controller,
                minLines: 1,
                maxLines: 4,
                placeholder: 'Add a comment',
                padding: const EdgeInsets.all(12),
              ),
              if (pendingPhoto != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(CupertinoIcons.photo, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        pendingPhoto!.name,
                        style: AppTypography.bodySm,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: onClearPhoto,
                      child: const Text('Remove'),
                    ),
                  ],
                ),
              ],
              if (error != null) ...[
                const SizedBox(height: 8),
                Text(
                  error!,
                  style: AppTypography.bodySm.copyWith(
                    color: CupertinoColors.systemRed,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: isSending ? null : onPickPhoto,
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(CupertinoIcons.photo),
                        SizedBox(width: 4),
                        Text('Add photo'),
                      ],
                    ),
                  ),
                  const Spacer(),
                  CupertinoButton.filled(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                    onPressed: isSending ? null : onSend,
                    child: Text(isSending ? 'Sending...' : 'Send'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MaintenanceImpactPanel extends StatelessWidget {
  const _MaintenanceImpactPanel({required this.request});

  final MaintenanceRequest request;

  @override
  Widget build(BuildContext context) {
    final impactEvent = request.events
        .where(
          (event) =>
              event.type == 'work_order_sync' &&
              (event.message ?? '').toLowerCase().contains('impact'),
        )
        .lastOrNull;
    final scheduledEvent = request.events
        .where(
          (event) =>
              event.type == 'work_order_sync' &&
              ((event.message ?? '').toLowerCase().contains('scheduled') ||
                  request.status == 'assigned'),
        )
        .lastOrNull;

    if (impactEvent == null && scheduledEvent == null) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle('Maintenance impact'),
        const SizedBox(height: 12),
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Resident notice',
                style: AppTypography.body.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                impactEvent?.message ??
                    'Maintenance work has been scheduled for your request.',
                style: AppTypography.bodySm.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              _InfoRow(
                label: 'Date',
                value: _formatDate(
                  scheduledEvent?.createdAt ?? impactEvent?.createdAt,
                ),
              ),
              _InfoRow(
                label: 'Time window',
                value: scheduledEvent == null
                    ? 'To be shared by your building team'
                    : 'Scheduled window confirmed',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RequestContext extends StatelessWidget {
  const _RequestContext({required this.request});

  final MaintenanceRequest request;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle('Request details'),
          const SizedBox(height: 12),
          _InfoRow(
            label: 'Visibility',
            value: request.visibility == 'building'
                ? 'Building issue'
                : 'Private',
          ),
          _InfoRow(label: 'Source', value: _label(request.source)),
          if (request.asset != null)
            _InfoRow(label: 'Asset', value: request.asset!.name),
          if (request.attachments.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'Photos',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 110,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: request.attachments.length,
                separatorBuilder: (_, index) =>
                    const SizedBox(width: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final attachment = request.attachments[index];
                  return AuthenticatedDocumentImage(
                    url: attachment.fileUrl,
                    width: 110,
                    height: 110,
                    borderRadius: AppRadius.md,
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({required this.event, required this.isLast});

  final MaintenanceEvent event;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: _eventColor(event.type),
                    shape: BoxShape.circle,
                  ),
                ),
                if (!isLast)
                  Expanded(child: Container(width: 2, color: AppColors.border)),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16, left: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _eventLabel(event.type),
                    style: AppTypography.body.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (event.message != null && event.message!.trim().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        event.message!,
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  if (event.createdAt != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        _formatDate(event.createdAt),
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _eventLabel(String type) {
    return switch (type) {
      'created' => 'Submitted',
      'confirmed' => 'Confirmed by management',
      'assigned' => 'Work Order Created',
      'in_progress' => 'In progress',
      'completed' => 'Completed',
      'cancelled' => 'Cancelled',
      'work_order_sync' => 'Request update',
      'resident_comment' => 'You commented',
      'staff_reply' => 'Building team replied',
      'resident_photo_added' => 'You added a photo',
      'staff_photo_added' => 'Building team added a photo',
      _ => type.replaceAll('_', ' '),
    };
  }

  Color _eventColor(String type) {
    return switch (type) {
      'completed' => CupertinoColors.systemGreen,
      'cancelled' => CupertinoColors.systemRed,
      'resident_comment' || 'staff_reply' => CupertinoColors.systemBlue,
      _ => AppColors.primary,
    };
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.event});

  final MaintenanceEvent event;

  @override
  Widget build(BuildContext context) {
    final fromResident =
        event.type == 'resident_comment' ||
        event.type == 'resident_photo_added';
    return Align(
      alignment: fromResident ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        constraints: const BoxConstraints(maxWidth: 290),
        decoration: BoxDecoration(
          color: fromResident ? AppColors.primary : AppColors.muted,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              event.message ?? 'Photo added.',
              style: AppTypography.bodySm.copyWith(
                color: fromResident
                    ? CupertinoColors.white
                    : AppColors.textPrimary,
              ),
            ),
            if (event.createdAt != null) ...[
              const SizedBox(height: 4),
              Text(
                _formatDate(event.createdAt),
                style: AppTypography.caption.copyWith(
                  color: fromResident
                      ? CupertinoColors.white.withValues(alpha: 0.78)
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LifecycleStep {
  const _LifecycleStep(this.label, this.icon);

  final String label;
  final IconData icon;
}

class _LifecycleRow extends StatelessWidget {
  const _LifecycleRow({
    required this.step,
    required this.completed,
    required this.current,
    required this.isLast,
  });

  final _LifecycleStep step;
  final bool completed;
  final bool current;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final active = completed || current;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: active ? AppColors.primary : AppColors.muted,
                shape: BoxShape.circle,
              ),
              child: Icon(
                completed ? CupertinoIcons.checkmark : step.icon,
                size: 15,
                color: active ? CupertinoColors.white : AppColors.textSecondary,
              ),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 30,
                color: completed ? AppColors.primary : AppColors.border,
              ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              current ? '${step.label} · Current' : step.label,
              style: AppTypography.body.copyWith(
                fontWeight: current ? FontWeight.w700 : FontWeight.w500,
                color: active ? AppColors.textPrimary : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.icon,
    this.highlighted = false,
  });

  final String label;
  final IconData icon;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: highlighted
            ? AppColors.primary.withValues(alpha: 0.12)
            : AppColors.muted,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: highlighted ? AppColors.primary : AppColors.textSecondary,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTypography.caption.copyWith(
              color: highlighted ? AppColors.primary : AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            width: 82,
            child: Text(
              label,
              style: AppTypography.bodySm.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTypography.bodySm.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

List<MaintenanceEvent> _residentVisibleEvents(MaintenanceRequest request) {
  return request.events
      .where((event) => !event.type.contains('internal'))
      .toList();
}

int _currentLifecycleIndex(MaintenanceRequest request) {
  if (request.status == 'resolved' || request.status == 'closed') return 5;
  if (request.status == 'in_progress') return 4;
  if (_hasEvent(request, 'scheduled') ||
      _hasEventMessage(request, 'scheduled')) {
    return 3;
  }
  if (request.workOrderId != null ||
      request.triageStatus == 'converted' ||
      request.triageStatus == 'merged' ||
      _hasEvent(request, 'assigned')) {
    return 2;
  }
  if (request.confirmedAt != null ||
      request.triageStatus == 'under_review' ||
      _hasEvent(request, 'confirmed')) {
    return 1;
  }
  return 0;
}

bool _hasEvent(MaintenanceRequest request, String type) {
  return request.events.any((event) => event.type == type);
}

bool _hasEventMessage(MaintenanceRequest request, String value) {
  return request.events.any(
    (event) => (event.message ?? '').toLowerCase().contains(value),
  );
}

String _statusLabel(MaintenanceRequest request) {
  if (request.status == 'resolved' || request.status == 'closed') {
    return 'Completed';
  }
  if (request.status == 'in_progress') return 'In progress';
  if (_currentLifecycleIndex(request) >= 3) return 'Scheduled';
  if (_currentLifecycleIndex(request) >= 2) return 'Work Order Created';
  if (_currentLifecycleIndex(request) >= 1) return 'Under Review';
  return 'Submitted';
}

String _label(String value) {
  return value
      .split('_')
      .map(
        (part) => part.isEmpty
            ? part
            : '${part[0].toUpperCase()}${part.substring(1)}',
      )
      .join(' ');
}

String _formatDate(String? iso) {
  if (iso == null || iso.isEmpty) return 'To be announced';
  final parsed = DateTime.tryParse(iso)?.toLocal();
  if (parsed == null) return iso;
  final hour = parsed.hour % 12 == 0 ? 12 : parsed.hour % 12;
  final minute = parsed.minute.toString().padLeft(2, '0');
  final suffix = parsed.hour >= 12 ? 'PM' : 'AM';
  return '${parsed.month}/${parsed.day}/${parsed.year} at $hour:$minute $suffix';
}
