import 'package:flutter/material.dart';

import '../theme/admin_theme.dart';

/// A reusable status badge widget for TKA Operations admin panel.
///
/// Displays a colored pill/badge for various operational and transactional
/// statuses, with optional interactive dropdown indicator and customizable
/// font size.
class AdminStatusBadge extends StatelessWidget {
  /// The operational or transactional status text (e.g. 'Lunas', 'Tepat Waktu',
  /// 'Aktif', 'Boarding', 'Menunggu', 'Menunggu Pembayaran', 'Refund',
  /// 'Terlambat', 'Dibatalkan', 'Tiba', 'Non-aktif').
  final String status;

  /// Whether the badge indicates interactivity by displaying a dropdown arrow.
  final bool isInteractive;

  /// Optional custom font size for the status text. Defaults to 11.
  final double? fontSize;

  /// Optional callback triggered when the badge is tapped.
  final VoidCallback? onTap;

  /// Creates a reusable [AdminStatusBadge] pill.
  const AdminStatusBadge({
    super.key,
    required this.status,
    this.isInteractive = false,
    this.fontSize,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AdminTheme.statusColor(status);
    final effectiveFontSize = fontSize ?? 11.0;

    final badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: colors.bg,
        borderRadius: AdminTheme.badgeRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            status,
            style: TextStyle(
              fontSize: effectiveFontSize,
              fontWeight: FontWeight.w800,
              color: colors.text,
            ),
          ),
          if (isInteractive) ...[
            const SizedBox(width: 4),
            Icon(
              Icons.arrow_drop_down,
              size: effectiveFontSize + 3.0,
              color: colors.text,
            ),
          ],
        ],
      ),
    );

    if (onTap != null) {
      return GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: badge,
      );
    }

    return badge;
  }
}
