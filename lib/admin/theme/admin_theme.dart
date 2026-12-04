import 'package:flutter/material.dart';

// Re-export shared services & screens for convenient centralized admin access
export '../../login/login_screen.dart';
export '../../services/admin_service.dart';
export '../../services/session_service.dart';

/// Navigation item model for TKA Operations bottom navigation
class AdminNavItem {
  final int index;
  final String label;
  final IconData icon;
  final IconData? activeIcon;

  const AdminNavItem({
    required this.index,
    required this.label,
    required this.icon,
    this.activeIcon,
  });
}

/// Centralized TKA Operations Design System and Theme configuration.
/// Single source of truth for all admin pages across the application.
abstract final class AdminTheme {
  // Prevent instantiation
  AdminTheme._();

  // ============================================================================
  // 1. COLOR PALETTE CONSTANTS
  // ============================================================================

  /// Deep Navy Primary brand color: #062056
  static const Color deepNavy = Color(0xFF062056);

  /// Deep Navy Dark variant: #041433
  static const Color deepNavyDark = Color(0xFF041433);

  /// Deep Navy Light variant: #092C78
  static const Color deepNavyLight = Color(0xFF092C78);

  /// Orange Accent brand color: #F26716
  static const Color orange = Color(0xFFF26716);

  /// Orange Light variant: #FF944D
  static const Color orangeLight = Color(0xFFFF944D);

  /// Scaffold & app background color: #F1F5F9
  static const Color background = Color(0xFFF1F5F9);

  /// Pure card white: Colors.white
  static const Color cardWhite = Colors.white;

  /// Primary high-contrast text: #0F172A
  static const Color textPrimary = Color(0xFF0F172A);

  /// Secondary subdued text: #64748B
  static const Color textSecondary = Color(0xFF64748B);

  /// Muted / disabled text & placeholders: #94A3B8
  static const Color textMuted = Color(0xFF94A3B8);

  /// Standard divider & card border: #E2E8F0
  static const Color border = Color(0xFFE2E8F0);

  /// Semantic Success color: #10B981
  static const Color success = Color(0xFF10B981);

  /// Semantic Error / Danger color: #EF4444
  static const Color error = Color(0xFFEF4444);

  /// Semantic Warning color: #F59E0B
  static const Color warning = Color(0xFFF59E0B);

  /// Semantic Info color: #38BDF8
  static const Color info = Color(0xFF38BDF8);

  // Aliases for design system naming consistency
  static const Color deepNavyPrimary = deepNavy;
  static const Color orangeAccent = orange;
  static const Color card = cardWhite;

  // ============================================================================
  // 2. TYPOGRAPHY CONSTANTS & GETTERS
  // ============================================================================

  /// Heading XL: 18px, FontWeight.w800
  static const TextStyle headingXL = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w800,
    color: textPrimary,
    letterSpacing: -0.2,
  );

  /// Heading L: 16px, FontWeight.w800
  static const TextStyle headingL = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w800,
    color: textPrimary,
    letterSpacing: -0.2,
  );

  /// Heading M: 14px, FontWeight.w800
  static const TextStyle headingM = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w800,
    color: textPrimary,
  );

  /// Body: 13px, FontWeight.w600
  static const TextStyle body = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: textPrimary,
    height: 1.4,
  );

  /// Body Bold: 13px, FontWeight.w800
  static const TextStyle bodyBold = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w800,
    color: textPrimary,
    height: 1.4,
  );

  /// Caption: 11px, FontWeight.w600
  static const TextStyle caption = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    color: textSecondary,
  );

  /// Caption Bold: 11px, FontWeight.w800
  static const TextStyle captionBold = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w800,
    color: textPrimary,
  );

  /// Overline: 10px, FontWeight.w700, letterSpacing 1.0
  static const TextStyle overline = TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.0,
    color: textMuted,
  );

  // ============================================================================
  // 3. SPACING & SIZING CONSTANTS
  // ============================================================================

  /// Standard admin page padding: EdgeInsets.fromLTRB(16, 0, 16, 24)
  static const EdgeInsets pagePadding = EdgeInsets.fromLTRB(16, 0, 16, 24);

  /// Internal card padding: EdgeInsets.all(16)
  static const EdgeInsets cardPadding = EdgeInsets.all(16);

  /// Standard card vertical separation: EdgeInsets.only(bottom: 12)
  static const EdgeInsets cardMarginBottom = EdgeInsets.only(bottom: 12);

  /// Standard section gap: SizedBox(height: 16)
  static const SizedBox sectionGap = SizedBox(height: 16);

  // ============================================================================
  // 4. COMPONENT RADII, BORDERS & SHADOWS
  // ============================================================================

  /// Card border radius: 16px
  static const BorderRadius cardRadius = BorderRadius.all(Radius.circular(16));

  /// Button border radius: 12px
  static const BorderRadius buttonRadius = BorderRadius.all(
    Radius.circular(12),
  );

  /// Badge border radius: 8px
  static const BorderRadius badgeRadius = BorderRadius.all(Radius.circular(8));

  /// Input border radius: 12px
  static const BorderRadius inputRadius = BorderRadius.all(Radius.circular(12));

  /// Card subtle elevation shadow
  static const BoxShadow cardShadow = BoxShadow(
    color: Color(0x06000000),
    blurRadius: 8,
    offset: Offset(0, 3),
  );

  /// Card stroke border
  static const Border cardBorder = Border.fromBorderSide(
    BorderSide(color: border),
  );

  // ============================================================================
  // 5. COMPONENT DECORATIONS & BUTTON STYLES
  // ============================================================================

  /// Standard flat bordered card decoration
  static const BoxDecoration cardDecoration = BoxDecoration(
    color: cardWhite,
    borderRadius: cardRadius,
    border: cardBorder,
  );

  /// Elevated card decoration with subtle shadow and stroke
  static const BoxDecoration elevatedCardDecoration = BoxDecoration(
    color: cardWhite,
    borderRadius: cardRadius,
    border: cardBorder,
    boxShadow: [cardShadow],
  );

  /// Default input decoration template for TextFields
  static InputDecoration get inputDecoration => InputDecoration(
    filled: true,
    fillColor: cardWhite,
    hintStyle: const TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: textMuted,
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    border: OutlineInputBorder(
      borderRadius: inputRadius,
      borderSide: const BorderSide(color: border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: inputRadius,
      borderSide: const BorderSide(color: border),
    ),
    focusedBorder: const OutlineInputBorder(
      borderRadius: inputRadius,
      borderSide: BorderSide(color: deepNavy, width: 1.5),
    ),
    errorBorder: const OutlineInputBorder(
      borderRadius: inputRadius,
      borderSide: BorderSide(color: error),
    ),
    focusedErrorBorder: const OutlineInputBorder(
      borderRadius: inputRadius,
      borderSide: BorderSide(color: error, width: 1.5),
    ),
  );

  /// Helper to create a configured InputDecoration with custom hints/icons
  static InputDecoration makeInputDecoration({
    String? labelText,
    String? hintText,
    Widget? prefixIcon,
    Widget? suffixIcon,
  }) {
    return inputDecoration.copyWith(
      labelText: labelText,
      hintText: hintText,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
    );
  }

  /// Primary button style (Deep Navy, 12px radius, zero elevation)
  static ButtonStyle get primaryButton => ElevatedButton.styleFrom(
    backgroundColor: deepNavy,
    foregroundColor: Colors.white,
    elevation: 0,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    shape: const RoundedRectangleBorder(borderRadius: buttonRadius),
    textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
  );

  /// Secondary button style (Orange Accent, 12px radius, zero elevation)
  static ButtonStyle get secondaryButton => ElevatedButton.styleFrom(
    backgroundColor: orange,
    foregroundColor: Colors.white,
    elevation: 0,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    shape: const RoundedRectangleBorder(borderRadius: buttonRadius),
    textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
  );

  /// Outlined button style (Bordered, 12px radius)
  static ButtonStyle get outlinedButton => OutlinedButton.styleFrom(
    foregroundColor: textPrimary,
    side: const BorderSide(color: border),
    elevation: 0,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    shape: const RoundedRectangleBorder(borderRadius: buttonRadius),
    textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
  );

  // Button style aliases
  static ButtonStyle get primaryButtonStyle => primaryButton;
  static ButtonStyle get secondaryButtonStyle => secondaryButton;
  static ButtonStyle get outlinedButtonStyle => outlinedButton;

  // ============================================================================
  // 6. BOTTOM NAVIGATION SPECIFICATION (5 Items)
  // ============================================================================

  /// Complete 5-item admin bottom navigation item definition
  static const List<AdminNavItem> bottomNavStructure = [
    AdminNavItem(
      index: 0,
      label: 'Dashboard',
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard,
    ),
    AdminNavItem(
      index: 1,
      label: 'Operasional',
      icon: Icons.train_outlined,
      activeIcon: Icons.train,
    ),
    AdminNavItem(
      index: 2,
      label: 'Pemesanan',
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long,
    ),
    AdminNavItem(
      index: 3,
      label: 'Pembayaran',
      icon: Icons.payments_outlined,
      activeIcon: Icons.payments,
    ),
    AdminNavItem(
      index: 4,
      label: 'Lainnya',
      icon: Icons.more_horiz_outlined,
      activeIcon: Icons.more_horiz,
    ),
  ];

  /// Material BottomNavigationBar items list
  static List<BottomNavigationBarItem> get bottomNavItems => bottomNavStructure
      .map(
        (item) => BottomNavigationBarItem(
          icon: Icon(item.icon),
          activeIcon: Icon(item.activeIcon ?? item.icon),
          label: item.label,
        ),
      )
      .toList();

  // ============================================================================
  // 7. STATUS BADGE COLOR HELPER
  // ============================================================================

  /// Returns background and text colors `({Color bg, Color text})` for status badges.
  /// Handles booking, train schedule, payment, and account status strings.
  static ({Color bg, Color text}) statusColor(String status) {
    final s = status.trim().toLowerCase();

    switch (s) {
      // Success states
      case 'lunas':
      case 'tepat waktu':
      case 'aktif':
      case 'berhasil':
      case 'sukses':
      case 'paid':
      case 'success':
        return (
          bg: const Color(0x1F10B981), // 12% alpha green
          text: const Color(0xFF059669),
        );

      // Warning / Pending states
      case 'boarding':
      case 'menunggu':
      case 'menunggu pembayaran':
      case 'pending':
      case 'proses':
      case 'sedang diproses':
        return (
          bg: const Color(0x1FF59E0B), // 12% alpha amber
          text: const Color(0xFFD97706),
        );

      // Error / Cancelled / Refund states
      case 'refund':
      case 'terlambat':
      case 'dibatalkan':
      case 'batal':
      case 'gagal':
      case 'failed':
      case 'nonaktif':
      case 'non-aktif':
        return (
          bg: const Color(0x1FEF4444), // 12% alpha red
          text: const Color(0xFFDC2626),
        );

      default:
        if (s.contains('terlambat') || s.contains('delay')) {
          return (bg: const Color(0x1FEF4444), text: const Color(0xFFDC2626));
        }
        return (
          bg: const Color(0x1F64748B), // 12% alpha slate
          text: const Color(0xFF475569),
        );
    }
  }

  /// Helper badge widget generator for consistent pill rendering
  static Widget statusBadge(
    String status, {
    bool isInteractive = false,
    VoidCallback? onTap,
  }) {
    final colors = statusColor(status);
    final content = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: colors.bg, borderRadius: badgeRadius),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            status,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: colors.text,
            ),
          ),
          if (isInteractive) ...[
            const SizedBox(width: 4),
            Icon(Icons.arrow_drop_down, size: 14, color: colors.text),
          ],
        ],
      ),
    );

    if (onTap != null) {
      return GestureDetector(onTap: onTap, child: content);
    }
    return content;
  }

  // ============================================================================
  // 8. FORMATTING HELPERS
  // ============================================================================

  /// Indonesian month abbreviations
  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  /// Formats amount into thousands-separated Indonesian rupiah number (e.g. 1500000 -> "1.500.000")
  static String formatCurrency(double amount) {
    final isNegative = amount < 0;
    final absAmount = amount.abs();
    final str = absAmount.toInt().toString();
    final buffer = StringBuffer();
    int count = 0;
    for (int i = str.length - 1; i >= 0; i--) {
      buffer.write(str[i]);
      count++;
      if (count % 3 == 0 && i != 0) {
        buffer.write('.');
      }
    }
    final formatted = buffer.toString().split('').reversed.join('');
    return isNegative ? '-$formatted' : formatted;
  }

  /// Compact currency format (e.g. 45000000 -> "45.0 Jt", 1500000000 -> "1.5 M")
  static String formatCompactCurrency(double amount) {
    final absAmount = amount.abs();
    final isNegative = amount < 0;
    final sign = isNegative ? '-' : '';

    if (absAmount >= 1000000000) {
      final billions = (absAmount / 1000000000).toStringAsFixed(1);
      return '$sign$billions M';
    }
    if (absAmount >= 1000000) {
      final millions = (absAmount / 1000000).toStringAsFixed(1);
      return '$sign$millions Jt';
    }
    if (absAmount >= 1000) {
      final thousands = (absAmount / 1000).toStringAsFixed(1);
      return '$sign$thousands Rb';
    }
    return formatCurrency(amount);
  }

  /// Formats date-time into localized Indonesian format (e.g. "15 Nov 14:30 WIB")
  static String formatDateTime(DateTime dt) {
    final month = (dt.month >= 1 && dt.month <= 12)
        ? _months[dt.month - 1]
        : dt.month.toString().padLeft(2, '0');
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '${dt.day} $month $hour:$minute WIB';
  }

  /// Formats amount with 'Rp' prefix (e.g. "Rp 1.500.000")
  static String formatRupiah(double amount) => 'Rp ${formatCurrency(amount)}';

  /// Formats compact amount with 'Rp' prefix (e.g. "Rp 45.0 Jt")
  static String formatCompactRupiah(double amount) =>
      'Rp ${formatCompactCurrency(amount)}';
}
