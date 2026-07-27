import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/design_system.dart';
import '../../../widgets/operational_bottom_sheet.dart';
import '../../inventory/models/inventory_item.dart';
import '../../inventory/services/inventory_service.dart';
import '../services/work_order_parts_service.dart';

class StaffWorkOrderPartsSection extends ConsumerStatefulWidget {
  const StaffWorkOrderPartsSection({
    super.key,
    required this.workOrderId,
    this.canEdit = true,
  });

  final String workOrderId;
  final bool canEdit;

  @override
  ConsumerState<StaffWorkOrderPartsSection> createState() =>
      _StaffWorkOrderPartsSectionState();
}

class _StaffWorkOrderPartsSectionState extends ConsumerState<StaffWorkOrderPartsSection> {
  List<WorkOrderPartUsageModel> _parts = [];
  bool _loading = true;
  String? _error;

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
      final service = ref.read(workOrderPartsServiceProvider);
      final parts = await service.list(widget.workOrderId);
      if (!mounted) return;
      setState(() {
        _parts = parts;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load parts usage.';
        _loading = false;
      });
    }
  }

  Future<void> _remove(String usageId) async {
    final service = ref.read(workOrderPartsServiceProvider);
    await service.remove(workOrderId: widget.workOrderId, usageId: usageId);
    await _load();
  }

  Future<void> _showAddPartSheet() async {
    await showOperationalSheet<void>(
      context: context,
      title: 'Add used part',
      child: _AddPartSheet(
        workOrderId: widget.workOrderId,
        onAdded: _load,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: CupertinoActivityIndicator(),
      );
    }

    if (_error != null) {
      return Text(_error!, style: AppTypography.caption.copyWith(color: AppColors.error));
    }

    final total = _parts.fold<double>(0, (sum, part) => sum + part.totalCost);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text('Parts used', style: AppTypography.label)),
            if (widget.canEdit)
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: _showAddPartSheet,
                child: Text(
                  'Add part',
                  style: AppTypography.caption.copyWith(color: AppColors.primary),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        if (_parts.isEmpty)
          Text(
            'No parts recorded on this work order.',
            style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
          )
        else
          ..._parts.map(
            (part) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(part.partName ?? part.inventoryItemId, style: AppTypography.body),
                        Text(
                          'Qty ${part.quantity} · \$${part.totalCost.toStringAsFixed(2)}'
                          '${part.quantityOnHand != null ? ' · ${part.quantityOnHand} on hand' : ''}',
                          style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  if (widget.canEdit)
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: () => _remove(part.id),
                      child: Text(
                        'Remove',
                        style: AppTypography.caption.copyWith(color: AppColors.error),
                      ),
                    ),
                ],
              ),
            ),
          ),
        if (_parts.isNotEmpty)
          Text(
            'Total parts cost: \$${total.toStringAsFixed(2)}',
            style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
          ),
      ],
    );
  }
}

class _AddPartSheet extends ConsumerStatefulWidget {
  const _AddPartSheet({
    required this.workOrderId,
    required this.onAdded,
  });

  final String workOrderId;
  final Future<void> Function() onAdded;

  @override
  ConsumerState<_AddPartSheet> createState() => _AddPartSheetState();
}

class _AddPartSheetState extends ConsumerState<_AddPartSheet> {
  final _searchController = TextEditingController();
  List<InventoryItemModel> _items = [];
  InventoryItemModel? _selected;
  int _quantity = 1;
  bool _loading = true;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadItems);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadItems({String? search}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final service = ref.read(inventoryServiceProvider);
      final items = await service.list(search: search);
      if (!mounted) return;
      setState(() {
        _items = items.where((item) => item.quantityOnHand > 0).toList();
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load inventory.';
        _loading = false;
      });
    }
  }

  Future<void> _submit() async {
    final selected = _selected;
    if (selected == null) {
      setState(() => _error = 'Select a part.');
      return;
    }
    if (_quantity < 1) {
      setState(() => _error = 'Quantity must be at least 1.');
      return;
    }
    if (_quantity > selected.quantityOnHand) {
      setState(() => _error = 'Not enough stock on hand.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final service = ref.read(workOrderPartsServiceProvider);
      await service.consume(
        workOrderId: widget.workOrderId,
        inventoryItemId: selected.id,
        quantity: _quantity,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      await widget.onAdded();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to add part. Check quantity and try again.';
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 420,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CupertinoSearchTextField(
              controller: _searchController,
              placeholder: 'Search parts',
              onChanged: (value) => _loadItems(search: value),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Text(
                  _error!,
                  style: AppTypography.caption.copyWith(color: AppColors.error),
                ),
              ),
            Expanded(
              child: _loading
                  ? const Center(child: CupertinoActivityIndicator())
                  : ListView.builder(
                      itemCount: _items.length,
                      itemBuilder: (context, index) {
                        final item = _items[index];
                        final selected = _selected?.id == item.id;
                        return CupertinoButton(
                          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                          onPressed: () => setState(() {
                            _selected = item;
                            if (_quantity > item.quantityOnHand) {
                              _quantity = item.quantityOnHand;
                            }
                          }),
                          child: Row(
                            children: [
                              Icon(
                                selected
                                    ? CupertinoIcons.check_mark_circled_solid
                                    : CupertinoIcons.circle,
                                color: selected ? AppColors.primary : AppColors.textSecondary,
                                size: 20,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item.name, style: AppTypography.body),
                                    Text(
                                      '${item.quantityOnHand} on hand'
                                      '${item.unitCost != null ? ' · \$${item.unitCost!.toStringAsFixed(2)} each' : ''}',
                                      style: AppTypography.caption.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
            if (_selected != null) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: _quantity > 1 ? () => setState(() => _quantity -= 1) : null,
                    child: const Icon(CupertinoIcons.minus_circle),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                    child: Text('Qty $_quantity', style: AppTypography.body),
                  ),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: _quantity < _selected!.quantityOnHand
                        ? () => setState(() => _quantity += 1)
                        : null,
                    child: const Icon(CupertinoIcons.plus_circle),
                  ),
                ],
              ),
              CupertinoButton.filled(
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const CupertinoActivityIndicator()
                    : const Text('Add to work order'),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ],
        ),
      ),
    );
  }
}
