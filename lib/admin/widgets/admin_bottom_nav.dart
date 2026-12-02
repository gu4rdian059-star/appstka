import 'package:flutter/material.dart';
import '../theme/admin_theme.dart';

/// 5-item bottom navigation bar for TKA Operations Mobile Admin.
/// Items:
/// 1. Dashboard (Dashboard Utama)
/// 2. Operasional (Data Kereta / Jadwal Perjalanan)
/// 3. Pemesanan (Manajemen Pemesanan)
/// 4. Pembayaran (Manajemen Pembayaran)
/// 5. Lainnya (Quick Sheet / Drawer for all 10 modules)
class AdminBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onIndexChanged;
  final VoidCallback onMoreTap;

  const AdminBottomNav({
    super.key,
    required this.currentIndex,
    required this.onIndexChanged,
    required this.onMoreTap,
  });

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: AdminTheme.border, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 10,
            offset: Offset(0, -3),
          ),
        ],
      ),
      padding: EdgeInsets.only(
        top: 8,
        bottom: bottomPadding > 0 ? bottomPadding : 10,
        left: 8,
        right: 8,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(
            index: 0,
            icon: Icons.dashboard_outlined,
            activeIcon: Icons.dashboard_rounded,
            label: 'Dashboard',
          ),
          _buildNavItem(
            index: 1,
            icon: Icons.train_outlined,
            activeIcon: Icons.train_rounded,
            label: 'Operasional',
          ),
          _buildNavItem(
            index: 2,
            icon: Icons.receipt_long_outlined,
            activeIcon: Icons.receipt_long_rounded,
            label: 'Pemesanan',
          ),
          _buildNavItem(
            index: 3,
            icon: Icons.payments_outlined,
            activeIcon: Icons.payments_rounded,
            label: 'Pembayaran',
          ),
          _buildNavItem(
            index: 4,
            icon: Icons.grid_view_rounded,
            activeIcon: Icons.grid_view_rounded,
            label: 'Lainnya',
            isSpecialMore: true,
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
    bool isSpecialMore = false,
  }) {
    final isSelected = currentIndex == index && !isSpecialMore;

    return Expanded(
      child: InkWell(
        onTap: () {
          if (isSpecialMore) {
            onMoreTap();
          } else {
            onIndexChanged(index);
          }
        },
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AdminTheme.deepNavy.withValues(alpha: 0.1)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isSelected ? activeIcon : icon,
                  size: 22,
                  color: isSelected
                      ? AdminTheme.deepNavy
                      : isSpecialMore
                          ? AdminTheme.orange
                          : AdminTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected
                      ? AdminTheme.deepNavy
                      : isSpecialMore
                          ? AdminTheme.orange
                          : AdminTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
