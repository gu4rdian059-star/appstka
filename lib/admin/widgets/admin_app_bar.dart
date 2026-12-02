import 'package:flutter/material.dart';
import '../theme/admin_theme.dart';

/// Standardized Top Navigation Bar for TKA Operations Mobile Admin.
/// Matches the reference design with hamburger menu, module title, status badge,
/// notification icon with indicator, and user profile avatar.
///
/// Always shows hamburger (☰) on all 10 main module pages.
/// showBackButton is reserved for sub-detail pages only.
class AdminAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String? subtitle;
  final String? statusBadgeText;
  final Color? statusBadgeColor;
  final bool showBackButton;
  final VoidCallback? onBackTap;
  final VoidCallback? onMenuTap;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onAvatarTap;
  final List<Widget>? actions;

  const AdminAppBar({
    super.key,
    this.title = 'Dashboard Overview',
    this.subtitle,
    this.statusBadgeText = 'OCC ONLINE',
    this.statusBadgeColor,
    this.showBackButton = false,
    this.onBackTap,
    this.onMenuTap,
    this.onNotificationTap,
    this.onAvatarTap,
    this.actions,
  });

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Container(
      padding: EdgeInsets.only(
        top: topPadding + 8,
        left: 16,
        right: 16,
        bottom: 8,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: AdminTheme.border, width: 1),
        ),
      ),
      child: Row(
        children: [
          // Left: Menu Hamburger or Back Button
          if (showBackButton)
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onBackTap ?? () => Navigator.of(context).maybePop(),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AdminTheme.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AdminTheme.border),
                  ),
                  child: const Icon(
                    Icons.arrow_back_rounded,
                    size: 20,
                    color: AdminTheme.deepNavy,
                  ),
                ),
              ),
            )
          else
            Builder(
              builder: (ctx) => Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onMenuTap ?? () => Scaffold.of(ctx).openDrawer(),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 38,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AdminTheme.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AdminTheme.border),
                    ),
                    child: const Icon(
                      Icons.menu_rounded,
                      size: 22,
                      color: AdminTheme.deepNavy,
                    ),
                  ),
                ),
              ),
            ),

          const SizedBox(width: 12),

          // Center: Title & Status Badge
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AdminTheme.textPrimary,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    if (statusBadgeText != null) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: statusBadgeColor?.withValues(alpha: 0.12) ??
                              const Color(0x1F10B981),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: statusBadgeColor?.withValues(alpha: 0.3) ??
                                const Color(0x4D10B981),
                            width: 0.8,
                          ),
                        ),
                        child: Text(
                          statusBadgeText!,
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: statusBadgeColor ?? const Color(0xFF10B981),
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  subtitle ?? 'TKA Velocity Enterprise Command Center',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: AdminTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),

          // Right: Custom actions or Notification + Avatar
          ...?actions,

          // Notification Icon
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onNotificationTap ??
                  () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Row(
                          children: [
                            Icon(Icons.notifications_active_rounded,
                                color: Colors.white, size: 18),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Semua sinyal jalur Jawa aman dan stabil (100%).',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                        backgroundColor: AdminTheme.deepNavy,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    );
                  },
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Icon(
                      Icons.notifications_none_rounded,
                      size: 22,
                      color: AdminTheme.textPrimary,
                    ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: AdminTheme.orange,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(width: 6),

          // User Avatar Pill
          GestureDetector(
            onTap: onAvatarTap ??
                () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text(
                        'Achmad Fauzi, S.T. - Super Admin (OCC Pusat)',
                        style: TextStyle(fontSize: 12),
                      ),
                      backgroundColor: AdminTheme.deepNavy,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  );
                },
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AdminTheme.deepNavy, AdminTheme.deepNavyLight],
                ),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AdminTheme.orange,
                  width: 1.5,
                ),
              ),
              alignment: Alignment.center,
              child: const Text(
                'AF',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
