import 'package:flutter/material.dart';

import '../theme/admin_theme.dart';

/// A reusable `AdminInfoCard` StatelessWidget for data cards across TKA Operations.
///
/// Provides consistent card styling:
/// - White background (`AdminTheme.cardWhite`)
/// - Border (`AdminTheme.cardBorder`)
/// - Subtle elevation shadow (`AdminTheme.cardShadow`)
/// - 16px border radius (`AdminTheme.cardRadius`)
/// - Standard internal card padding (`AdminTheme.cardPadding`)
/// - Standard bottom separation margin (`AdminTheme.cardMarginBottom`)
class AdminInfoCard extends StatelessWidget {
  /// The primary widget content to display inside the card.
  final Widget child;

  /// Optional callback executed when the card is tapped.
  final VoidCallback? onTap;

  /// Internal padding for the card content.
  /// Defaults to [AdminTheme.cardPadding] (16px all sides).
  final EdgeInsetsGeometry? padding;

  /// External margin around the card container.
  /// Defaults to [AdminTheme.cardMarginBottom] (12px at bottom).
  final EdgeInsetsGeometry? margin;

  const AdminInfoCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = AdminTheme.cardPadding,
    this.margin = AdminTheme.cardMarginBottom,
  });

  @override
  Widget build(BuildContext context) {
    Widget cardContent = Padding(
      padding: padding ?? AdminTheme.cardPadding,
      child: child,
    );

    if (onTap != null) {
      cardContent = InkWell(
        onTap: onTap,
        borderRadius: AdminTheme.cardRadius,
        child: cardContent,
      );
    }

    return Container(
      margin: margin ?? AdminTheme.cardMarginBottom,
      decoration: AdminTheme.elevatedCardDecoration,
      child: Material(
        color: Colors.transparent,
        borderRadius: AdminTheme.cardRadius,
        clipBehavior: Clip.antiAlias,
        child: cardContent,
      ),
    );
  }
}
