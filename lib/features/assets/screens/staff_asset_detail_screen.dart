import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/asset_detail.dart';
import '../services/asset_service.dart';

class StaffAssetDetailScreen extends ConsumerStatefulWidget {
  const StaffAssetDetailScreen({
    super.key,
    this.assetId,
    this.qrToken,
  });

  final String? assetId;
  final String? qrToken;

  @override
  ConsumerState<StaffAssetDetailScreen> createState() =>
      _StaffAssetDetailScreenState();
}

class _StaffAssetDetailScreenState extends ConsumerState<StaffAssetDetailScreen> {
  AssetDetailModel? _asset;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final service = ref.read(assetServiceProvider);
      final asset = widget.qrToken != null
          ? await service.lookupByQrToken(widget.qrToken!)
          : await service.getById(widget.assetId!);
      if (!mounted) return;
      setState(() {
        _asset = asset;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load asset.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Asset'),
      ),
      child: SafeArea(
        child: _loading
            ? const Center(child: CupertinoActivityIndicator())
            : _error != null
                ? Center(child: Text(_error!))
                : _asset == null
                    ? const Center(child: Text('Asset not found'))
                    : ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          Text(
                            _asset!.name,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${_asset!.assetCode} · ${_asset!.category}',
                            style: const TextStyle(
                              color: CupertinoColors.systemGrey,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _infoRow('Status', _asset!.status),
                          _infoRow('Location', _asset!.location),
                          _infoRow('Manufacturer', _asset!.manufacturer),
                          _infoRow('Model', _asset!.modelNumber),
                          _infoRow('Serial', _asset!.serialNumber),
                          _infoRow('Warranty', _asset!.warrantyExpiry),
                          _infoRow('Open work orders', '${_asset!.openWorkOrders}'),
                          if (_asset!.notes != null && _asset!.notes!.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            const Text(
                              'Notes',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 4),
                            Text(_asset!.notes!),
                          ],
                          if (_asset!.documents.isNotEmpty) ...[
                            const SizedBox(height: 20),
                            const Text(
                              'Documents',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ..._asset!.documents.map(
                              (doc) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  children: [
                                    const Icon(CupertinoIcons.doc_text, size: 20),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '${doc.fileName} (${doc.documentType})',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 24),
                          const Text(
                            'Read-only view (S10.1)',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: CupertinoColors.systemGrey,
                            ),
                          ),
                        ],
                      ),
      ),
    );
  }

  Widget _infoRow(String label, String? value) {
    if (value == null || value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(color: CupertinoColors.systemGrey),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
