import 'package:flutter/material.dart';
import '../theme/admin_theme.dart';

/// A reusable horizontal filter chips bar for the TKA Operations Admin module.
class AdminFilterChips extends StatelessWidget {
  /// The list of options to display as chips.
  final List<String> options;

  /// The currently selected option.
  final String selected;

  /// Callback invoked when an option is selected.
  final ValueChanged<String> onSelected;

  /// Optional padding around the scrollable chip container.
  final EdgeInsetsGeometry padding;

  const AdminFilterChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: padding,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: options.map((option) {
          final isSelected = option == selected;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(option),
              selected: isSelected,
              showCheckmark: false,
              onSelected: (_) => onSelected(option),
              backgroundColor: AdminTheme.cardWhite,
              selectedColor: AdminTheme.deepNavyPrimary,
              labelStyle: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? Colors.white : AdminTheme.textSecondary,
              ),
              side: BorderSide(
                color: isSelected
                    ? AdminTheme.deepNavyPrimary
                    : AdminTheme.border,
              ),
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(10)),
              ),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          );
        }).toList(),
      ),
    );
  }
}
