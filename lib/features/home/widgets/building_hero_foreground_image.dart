import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

class BuildingHeroForegroundImage extends StatelessWidget {
  const BuildingHeroForegroundImage({
    super.key,
    required this.imageUrl,
    this.buildingId,
    this.assetKey,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
    this.fadeDuration = const Duration(milliseconds: 280),
    this.imageProviderOverride,
  });

  final String? imageUrl;
  final String? buildingId;
  final String? assetKey;
  final BoxFit fit;
  final Alignment alignment;
  final Duration fadeDuration;

  @visibleForTesting
  final ImageProvider<Object>? imageProviderOverride;

  @override
  Widget build(BuildContext context) {
    final normalizedUrl = imageUrl?.trim();
    if (!_isValidAbsoluteUrl(normalizedUrl)) {
      return const SizedBox.shrink(key: Key('building_hero_foreground_empty'));
    }

    final provider =
        imageProviderOverride ?? CachedNetworkImageProvider(normalizedUrl!);

    return _ResolvedBuildingHeroForegroundImage(
      imageProvider: provider,
      fit: fit,
      alignment: alignment,
      fadeDuration: fadeDuration,
      onError: (error, stackTrace) {
        if (!kDebugMode) return;
        final uri = Uri.tryParse(normalizedUrl!);
        debugPrint(
          '[THEME_DIAGNOSTIC] building=${buildingId ?? '-'} '
          'foreground=${assetKey ?? '-'} imageFailure=${error.runtimeType} '
          'scheme=${uri?.scheme ?? '-'} host=${uri?.host ?? '-'} '
          'pathExtension=${_urlPathExtension(uri) ?? '-'}',
        );
      },
    );
  }
}

bool _isValidAbsoluteUrl(String? value) {
  if (value == null || value.isEmpty) return false;
  final uri = Uri.tryParse(value);
  return uri != null && uri.hasScheme && uri.host.isNotEmpty;
}

String? _urlPathExtension(Uri? uri) {
  if (uri == null || uri.pathSegments.isEmpty) return null;
  final filename = uri.pathSegments.last;
  final dot = filename.lastIndexOf('.');
  return dot >= 0 && dot < filename.length - 1
      ? filename.substring(dot + 1)
      : null;
}

class _ResolvedBuildingHeroForegroundImage extends StatefulWidget {
  const _ResolvedBuildingHeroForegroundImage({
    required this.imageProvider,
    required this.fit,
    required this.alignment,
    required this.fadeDuration,
    required this.onError,
  });

  final ImageProvider<Object> imageProvider;
  final BoxFit fit;
  final Alignment alignment;
  final Duration fadeDuration;
  final void Function(Object error, StackTrace? stackTrace) onError;

  @override
  State<_ResolvedBuildingHeroForegroundImage> createState() =>
      _ResolvedBuildingHeroForegroundImageState();
}

class _ResolvedBuildingHeroForegroundImageState
    extends State<_ResolvedBuildingHeroForegroundImage> {
  ImageStream? _imageStream;
  ImageStreamListener? _imageStreamListener;
  ImageInfo? _imageInfo;
  bool _hasError = false;
  bool _isVisible = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolveImage();
  }

  @override
  void didUpdateWidget(
    covariant _ResolvedBuildingHeroForegroundImage oldWidget,
  ) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageProvider != widget.imageProvider) {
      _resolveImage();
    }
  }

  @override
  void dispose() {
    _stopListening();
    _disposeImageInfo();
    super.dispose();
  }

  void _resolveImage() {
    final nextStream = widget.imageProvider.resolve(
      createLocalImageConfiguration(context),
    );
    if (_imageStream?.key == nextStream.key) return;

    _stopListening();
    _disposeImageInfo();
    _imageStream = nextStream;
    _hasError = false;
    _isVisible = false;

    _imageStreamListener = ImageStreamListener(
      (imageInfo, _) {
        if (!mounted) return;
        _disposeImageInfo();
        setState(() {
          _imageInfo = imageInfo;
          _hasError = false;
          _isVisible = false;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || _imageInfo == null) return;
          setState(() {
            _isVisible = true;
          });
        });
      },
      onError: (error, stackTrace) {
        widget.onError(error, stackTrace);
        if (!mounted) return;
        _disposeImageInfo();
        setState(() {
          _hasError = true;
          _isVisible = false;
        });
      },
    );
    _imageStream!.addListener(_imageStreamListener!);
  }

  void _stopListening() {
    if (_imageStream != null && _imageStreamListener != null) {
      _imageStream!.removeListener(_imageStreamListener!);
    }
    _imageStream = null;
    _imageStreamListener = null;
  }

  void _disposeImageInfo() {
    _imageInfo?.dispose();
    _imageInfo = null;
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      return const SizedBox.shrink(key: Key('building_hero_foreground_error'));
    }

    if (_imageInfo == null) {
      return const SizedBox.shrink(
        key: Key('building_hero_foreground_loading'),
      );
    }

    return TweenAnimationBuilder<double>(
      key: const Key('building_hero_foreground_fade'),
      tween: Tween<double>(begin: 0, end: _isVisible ? 1 : 0),
      duration: widget.fadeDuration,
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          key: const Key('building_hero_foreground_opacity'),
          opacity: value,
          child: child,
        );
      },
      child: RawImage(
        key: const Key('building_hero_foreground_image'),
        image: _imageInfo!.image,
        fit: widget.fit,
        alignment: widget.alignment,
        width: double.infinity,
        height: double.infinity,
        filterQuality: FilterQuality.medium,
      ),
    );
  }
}
