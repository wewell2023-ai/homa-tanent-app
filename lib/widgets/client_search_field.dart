import 'package:flutter/cupertino.dart';

import '../design_system/design_system.dart';

/// Lightweight in-memory list filter for resident screens.
class ClientSearchField extends StatelessWidget {
  const ClientSearchField({
    super.key,
    required this.controller,
    required this.onChanged,
    this.placeholder = 'Search…',
    this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String placeholder;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return CupertinoSearchTextField(
      controller: controller,
      placeholder: placeholder,
      onChanged: onChanged,
      onSuffixTap: onClear ??
          () {
            controller.clear();
            onChanged('');
          },
      style: AppTypography.body.copyWith(color: AppColors.textPrimary),
    );
  }
}

/// In-memory filter; extension ensures [T] is inferred from the list receiver.
extension FilterByQueryExtension<T> on List<T> {
  List<T> filterByQuery(
    String query,
    List<String? Function(T)> fields,
  ) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return this;

    return where((item) {
      for (final field in fields) {
        final value = field(item)?.toLowerCase() ?? '';
        if (value.contains(q)) return true;
      }
      return false;
    }).toList();
  }
}
