import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme.dart';
import '../../../core/debug/trace_401.dart';
import '../../../core/debug/auth_debug.dart';
import '../../../routes/route_paths.dart';
import '../../../services/api/dio_provider.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_text_field.dart';
import '../../../widgets/signed_in_account_bar.dart';
import '../../auth/providers/auth_provider.dart';
import '../../../core/active_building_provider.dart';
import '../../onboarding/screens/qr_scan_screen.dart';
import '../../onboarding/services/onboarding_service.dart';
import '../../onboarding/utils/join_slug_parser.dart';

class JoinBuildingScreen extends ConsumerStatefulWidget {
  const JoinBuildingScreen({super.key});

  @override
  ConsumerState<JoinBuildingScreen> createState() => _JoinBuildingScreenState();
}

class _JoinBuildingScreenState extends ConsumerState<JoinBuildingScreen> {
  final _slugController = TextEditingController();
  bool _loading = false;
  String? _error;
  BuildingJoinPreview? _preview;

  @override
  void dispose() {
    _slugController.dispose();
    super.dispose();
  }

  String? _resolveSlug() {
    final slug = parseJoinSlug(_slugController.text);
    if (slug == null || slug.isEmpty) {
      setState(() {
        _error = 'Enter an invite code or scan a building QR code.';
        _preview = null;
      });
      return null;
    }
    return slug;
  }

  Future<void> _scanQrCode() async {
    FocusScope.of(context).unfocus();
    final raw = await Navigator.of(
      context,
    ).push<String>(CupertinoPageRoute(builder: (_) => const QrScanScreen()));
    if (raw == null || raw.isEmpty || !mounted) return;

    final slug = parseJoinSlug(raw);
    if (slug == null || slug.isEmpty) {
      setState(() {
        _error = 'Could not read a building code from that QR.';
        _preview = null;
      });
      return;
    }

    _slugController.text = slug;
    await _previewBuilding();
  }

  Future<void> _previewBuilding() async {
    FocusScope.of(context).unfocus();
    final slug = _resolveSlug();
    if (slug == null) return;

    setState(() {
      _loading = true;
      _error = null;
      _preview = null;
    });

    try {
      final preview = await ref
          .read(onboardingServiceProvider)
          .previewBuilding(slug);
      if (!mounted) return;
      setState(() {
        _preview = preview;
        _loading = false;
      });
    } on DioException catch (error, stackTrace) {
      logDioException(error, stackTrace);
      log401Trace(
        'JoinBuildingScreen._previewBuilding',
        error,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      setState(() {
        _error = _buildingLookupErrorMessage(error);
        _loading = false;
      });
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Building not found or join is disabled.';
        _loading = false;
      });
    }
  }

  Future<void> _join() async {
    FocusScope.of(context).unfocus();
    final slug = _resolveSlug();
    if (slug == null) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      if (_preview == null) {
        await ref.read(onboardingServiceProvider).previewBuilding(slug);
      }
      final building = await ref
          .read(onboardingServiceProvider)
          .joinBuilding(slug);
      // Set the active building so subsequent /auth/me includes the X-Building-Id
      // header. This increases the chance the refreshed session reflects the
      // newly joined membership.
      Map<String, dynamic>? buildingMap;
      if (building['building'] is Map<String, dynamic>) {
        buildingMap = building['building'] as Map<String, dynamic>;
      } else {
        buildingMap = building;
      }
      final buildingId =
          (buildingMap['building_id'] ??
                  buildingMap['id'] ??
                  buildingMap['buildingId'])
              ?.toString();
      if (buildingId != null && buildingId.isNotEmpty) {
        try {
          ref.read(selectedActiveBuildingIdProvider.notifier).state =
              buildingId;
        } catch (_) {}
      }

      // update active building and refresh session once
      try {
        debugPrint('[JOIN] joined building id=$buildingId');
      } catch (_) {}
      await ref.read(authProvider.notifier).refreshSession();

      if (!mounted) return;
      context.go(RoutePaths.selectUnit);
    } on DioException catch (error, stackTrace) {
      logDioException(error, stackTrace);
      log401Trace('JoinBuildingScreen._join', error, stackTrace: stackTrace);
      if (!mounted) return;
      setState(() {
        _error = _buildingLookupErrorMessage(error);
        _loading = false;
      });
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not join this building. Check the code and try again.';
        _loading = false;
      });
    }
  }

  String _buildingLookupErrorMessage(DioException error) {
    final responseData = error.response?.data;
    final serverMessage = responseData is Map
        ? responseData['message']?.toString().trim().toLowerCase()
        : null;

    if ((error.response?.statusCode == 404 ||
            error.response?.statusCode == 500) &&
        (serverMessage == null || serverMessage == 'server error')) {
      return 'Building not found. Check the invite code or scan the building QR code again.';
    }

    return mapDioException(error).message;
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Join building'),
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => context.pop(),
          child: const Icon(CupertinoIcons.back),
        ),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            const SignedInAccountBar(),
            const SizedBox(height: AppSpacing.lg),
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: _loading ? null : _scanQrCode,
              child: const FaIcon(
                FontAwesomeIcons.qrcode,
                size: 72,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Center(
              child: CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                onPressed: _loading ? null : _scanQrCode,
                child: const Text(
                  'Tap to scan QR code',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const Text(
              'Or enter your building invite code below.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppTextField(
              controller: _slugController,
              label: 'Invite code / slug',
              placeholder: 'e.g. sunset-towers',
              autocorrect: false,
              onSubmitted: (_) => _previewBuilding(),
              onChanged: (_) {
                if (_preview != null || _error != null) {
                  setState(() {
                    _preview = null;
                    _error = null;
                  });
                }
              },
            ),
            if (_preview != null) ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _preview!.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (_preview!.city != null &&
                        _preview!.city!.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        _preview!.city!,
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xs),
                    const Text(
                      'You can join this building.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                _error!,
                style: const TextStyle(color: CupertinoColors.systemRed),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: _loading ? 'Working…' : 'Join building',
              onPressed: _loading ? null : _join,
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: 'Look up building',
              variant: AppButtonVariant.secondary,
              onPressed: _loading ? null : _previewBuilding,
            ),
          ],
        ),
      ),
    );
  }
}
