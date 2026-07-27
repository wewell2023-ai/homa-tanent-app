import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/documents/document_access_service.dart';
import 'skeleton_loader.dart';

/// Renders images from signed document URLs that require Bearer + tenant headers.
class AuthenticatedDocumentImage extends ConsumerStatefulWidget {
  const AuthenticatedDocumentImage({
    super.key,
    required this.url,
    this.width,
    this.height = 180,
    this.fit = BoxFit.cover,
    this.borderRadius = 12,
  });

  final String url;
  final double? width;
  final double height;
  final BoxFit fit;
  final double borderRadius;

  @override
  ConsumerState<AuthenticatedDocumentImage> createState() =>
      _AuthenticatedDocumentImageState();
}

class _AuthenticatedDocumentImageState
    extends ConsumerState<AuthenticatedDocumentImage> {
  Future<Uint8List>? _bytesFuture;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant AuthenticatedDocumentImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _load();
    }
  }

  void _load() {
    if (widget.url.isEmpty) {
      _bytesFuture = null;
      return;
    }
    _bytesFuture = ref.read(documentAccessServiceProvider).fetchBytes(widget.url);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.url.isEmpty) {
      return _errorBox();
    }

    return FutureBuilder<Uint8List>(
      future: _bytesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return SizedBox(
            height: widget.height,
            width: widget.width,
            child: SkeletonAppCard(height: widget.height),
          );
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return _errorBox();
        }

        return ClipRRect(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          child: Image.memory(
            snapshot.data!,
            width: widget.width ?? double.infinity,
            height: widget.height,
            fit: widget.fit,
          ),
        );
      },
    );
  }

  Widget _errorBox() {
    return SizedBox(
      height: widget.height,
      width: widget.width,
      child: ColoredBox(
        color: CupertinoColors.systemGrey5,
        child: const Center(child: Text('Unable to load photo')),
      ),
    );
  }
}
