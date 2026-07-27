import 'package:flutter/cupertino.dart';

import '../design_system/design_system.dart';
import 'client_search_field.dart';

/// Search + optional filter row — matches manager ListToolbar rhythm.
class FilterToolbar extends StatelessWidget {
  const FilterToolbar({
    super.key,
    required this.searchController,
    required this.onSearchChanged,
    this.searchPlaceholder = 'Search…',
    this.filters,
    this.onClear,
  });

  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final String searchPlaceholder;
  final Widget? filters;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: AppSurfaces.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClientSearchField(
            controller: searchController,
            onChanged: onSearchChanged,
            placeholder: searchPlaceholder,
            onClear: onClear,
          ),
          if (filters != null) ...[
            const SizedBox(height: AppSpacing.sm),
            filters!,
          ],
        ],
      ),
    );
  }
}
