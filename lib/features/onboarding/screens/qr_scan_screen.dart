import 'package:flutter/cupertino.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/theme.dart';

/// Full-screen QR scanner; returns the raw scanned value via [Navigator.pop].
class QrScanScreen extends StatefulWidget {
  const QrScanScreen({
    super.key,
    this.helperText =
        'Point your camera at the building join QR code in the lobby.',
    this.cameraUnavailableMessage =
        'Camera unavailable. Enter the building join link manually.',
  });

  final String helperText;
  final String cameraUnavailableMessage;

  @override
  State<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends State<QrScanScreen> {
  final _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
  );
  bool _handled = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    final value = capture.barcodes
        .map((barcode) => barcode.rawValue)
        .whereType<String>()
        .map((v) => v.trim())
        .firstWhere((v) => v.isNotEmpty, orElse: () => '');

    if (value.isEmpty) return;

    _handled = true;
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Scan QR code'),
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (context, error) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted && _error == null) {
                  setState(() => _error = error.errorCode.name);
                }
              });
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Text(
                    widget.cameraUnavailableMessage,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: CupertinoColors.white),
                  ),
                ),
              );
            },
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: CupertinoColors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Text(
                      widget.helperText,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: CupertinoColors.white),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (_error != null)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Text(
                  'Camera error: $_error',
                  style: const TextStyle(color: CupertinoColors.systemRed),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
