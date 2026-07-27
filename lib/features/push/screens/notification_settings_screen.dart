import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/design_system.dart';
import '../../../services/communication/communication_preferences_service.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/error_state.dart';
import '../../../widgets/loading_indicator.dart';
import '../providers/push_provider.dart';

class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends ConsumerState<NotificationSettingsScreen> {
  CommunicationPreferences? _draft;
  bool _isSaving = false;
  String? _error;

  Future<void> _save() async {
    final draft = _draft;
    if (draft == null) return;

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      await ref
          .read(communicationPreferencesServiceProvider)
          .save(draft);
      ref.invalidate(communicationPreferencesProvider);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(communicationPreferencesProvider);

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Notification settings'),
      ),
      child: SafeArea(
        child: settingsAsync.when(
          loading: () => const LoadingIndicator(message: 'Loading settings…'),
          error: (e, _) => ErrorState(message: e.toString()),
          data: (settings) {
            _draft ??= settings;

            return ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                Text(
                  'Communications preferences',
                  style: AppTypography.title.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Synced with your building account. Push token registration is unchanged.',
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                _ToggleRow(
                  title: 'Push notifications',
                  subtitle: 'Master switch for mobile alerts',
                  value: _draft!.pushEnabled,
                  onChanged: (value) => setState(
                    () => _draft = _draft!.copyWith(pushEnabled: value),
                  ),
                ),
                _ToggleRow(
                  title: 'In-app notifications',
                  value: _draft!.inAppEnabled,
                  onChanged: (value) => setState(
                    () => _draft = _draft!.copyWith(inAppEnabled: value),
                  ),
                ),
                _ToggleRow(
                  title: 'Announcements',
                  value: _draft!.announcementsEnabled,
                  enabled: _draft!.pushEnabled,
                  onChanged: (value) => setState(
                    () =>
                        _draft = _draft!.copyWith(announcementsEnabled: value),
                  ),
                ),
                _ToggleRow(
                  title: 'Conversations',
                  value: _draft!.conversationsEnabled,
                  enabled: _draft!.pushEnabled,
                  onChanged: (value) => setState(
                    () =>
                        _draft = _draft!.copyWith(conversationsEnabled: value),
                  ),
                ),
                _ToggleRow(
                  title: 'Maintenance / work orders',
                  value: _draft!.maintenanceUpdates,
                  enabled: _draft!.pushEnabled,
                  onChanged: (value) => setState(
                    () => _draft = _draft!.copyWith(maintenanceUpdates: value),
                  ),
                ),
                _ToggleRow(
                  title: 'Visitors',
                  value: _draft!.visitorsEnabled,
                  enabled: _draft!.pushEnabled,
                  onChanged: (value) => setState(
                    () => _draft = _draft!.copyWith(visitorsEnabled: value),
                  ),
                ),
                _ToggleRow(
                  title: 'Lost & Found',
                  value: _draft!.lostFoundEnabled,
                  enabled: _draft!.pushEnabled,
                  onChanged: (value) => setState(
                    () => _draft = _draft!.copyWith(lostFoundEnabled: value),
                  ),
                ),
                _ToggleRow(
                  title: 'Reservations',
                  value: _draft!.reservations,
                  enabled: _draft!.pushEnabled,
                  onChanged: (value) => setState(
                    () => _draft = _draft!.copyWith(reservations: value),
                  ),
                ),
                _ToggleRow(
                  title: 'Household updates',
                  value: _draft!.householdUpdates,
                  enabled: _draft!.pushEnabled,
                  onChanged: (value) => setState(
                    () => _draft = _draft!.copyWith(householdUpdates: value),
                  ),
                ),
                _ToggleRow(
                  title: 'Security alerts',
                  value: _draft!.securityAlerts,
                  enabled: _draft!.pushEnabled,
                  onChanged: (value) => setState(
                    () => _draft = _draft!.copyWith(securityAlerts: value),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Email (coming soon)',
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _ToggleRow(
                  title: 'Email — maintenance',
                  value: _draft!.emailMaintenance,
                  enabled: false,
                  onChanged: (_) {},
                ),
                _ToggleRow(
                  title: 'Email — announcements',
                  value: _draft!.emailAnnouncements,
                  enabled: false,
                  onChanged: (_) {},
                ),
                _ToggleRow(
                  title: 'Email — reservations',
                  value: _draft!.emailReservations,
                  enabled: false,
                  onChanged: (_) {},
                ),
                _ToggleRow(
                  title: 'Email — household',
                  value: _draft!.emailHousehold,
                  enabled: false,
                  onChanged: (_) {},
                ),
                _ToggleRow(
                  title: 'Email — security',
                  value: _draft!.emailSecurity,
                  enabled: false,
                  onChanged: (_) {},
                ),
                if (_error != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    _error!,
                    style: const TextStyle(color: AppColors.danger),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: _isSaving ? 'Saving…' : 'Save settings',
                  onPressed: _isSaving ? null : _save,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.enabled = true,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.body.copyWith(
                    color: enabled
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          CupertinoSwitch(
            value: value && enabled,
            onChanged: enabled ? onChanged : null,
          ),
        ],
      ),
    );
  }
}
