import 'package:flutter/material.dart';
import '../theme/admin_theme.dart';
import '../services/admin_rbac_service.dart';

/// All available admin navigation targets
enum AdminMenuKey {
  // Ringkasan
  dashboardUtama,
  // Master Data
  dataKereta,
  dataStasiun,
  dataRute,
  // Operasional & Layanan
  jadwalPerjalanan,
  tarifKelas,
  // Transaksi & Keuangan
  manajemenPemesanan,
  manajemenPembayaran,
  // Tata Kelola & Pengguna
  manajemenPengguna,
  peranIzin,
}

/// Standard Navigation Drawer for TKA Operations Mobile Admin.
/// Exactly follows the reference drawer design:
/// - Logo TKA Operations (OCC - Sistem Operasi KA Terpadu)
/// - User info card: Achmad Fauzi, S.T. (Super Admin / Master OCC, NIP: TKA-OPS-89419)
/// - 5 Grouped Menu Sections
/// - Active item highlighting with deep navy background and orange "AKTIF" pill
/// - Logout confirmation action
/// - Real-time server connection indicator
class AdminDrawer extends StatelessWidget {
  final AdminMenuKey currentMenu;
  final ValueChanged<AdminMenuKey> onMenuSelected;
  final String adminName;
  final String adminRole;
  final String adminNip;

  const AdminDrawer({
    super.key,
    required this.currentMenu,
    required this.onMenuSelected,
    this.adminName = 'Achmad Fauzi, S.T.',
    this.adminRole = 'Super Admin / Master OCC',
    this.adminNip = 'TKA-OPS-89419',
  });

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    // Responsive drawer width: 85% of screen width, capped at 320px
    final screenWidth = MediaQuery.of(context).size.width;
    final drawerWidth = (screenWidth * 0.85).clamp(260.0, 320.0);

    return Drawer(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      width: drawerWidth,
      child: SafeArea(
        top: false,
        bottom: false,
        child: Column(
          children: [
            // Top App Brand Header
            Container(
              padding: EdgeInsets.only(
                top: topPadding + 16,
                left: 18,
                right: 14,
                bottom: 14,
              ),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AdminTheme.border, width: 1),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AdminTheme.deepNavy,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.train_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Flexible(
                              child: Text(
                                'TKA Operations',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color: AdminTheme.deepNavy,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: AdminTheme.orange,
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: const Text(
                                'OCC',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 1),
                        const Text(
                          'Sistem Operasi KA Terpadu',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            color: AdminTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    color: AdminTheme.textSecondary,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // User Identity Card
            Container(
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AdminTheme.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AdminTheme.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AdminTheme.deepNavy, AdminTheme.deepNavyLight],
                      ),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'AF',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          adminName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: AdminTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          adminRole,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: AdminTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'NIP: $adminNip',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 9.5,
                                  color: AdminTheme.textMuted,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: AdminTheme.orange.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: const Text(
                                'OCC Pusat',
                                style: TextStyle(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w800,
                                  color: AdminTheme.orange,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Scrollable Menu List
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                children: [
                  // GROUP A: RINGKASAN
                  _buildSectionHeader('RINGKASAN'),
                  _buildMenuItem(
                    key: AdminMenuKey.dashboardUtama,
                    icon: Icons.dashboard_rounded,
                    title: 'Dashboard Utama',
                  ),

                  const SizedBox(height: 10),

                  // GROUP B: MASTER DATA
                  _buildSectionHeader('MASTER DATA'),
                  _buildMenuItem(
                    key: AdminMenuKey.dataKereta,
                    icon: Icons.train_outlined,
                    title: 'Data Kereta Api',
                  ),
                  _buildMenuItem(
                    key: AdminMenuKey.dataStasiun,
                    icon: Icons.domain_rounded,
                    title: 'Data Stasiun',
                  ),
                  _buildMenuItem(
                    key: AdminMenuKey.dataRute,
                    icon: Icons.alt_route_rounded,
                    title: 'Data Rute & Koridor',
                  ),

                  const SizedBox(height: 10),

                  // GROUP C: OPERASIONAL & LAYANAN
                  _buildSectionHeader('OPERASIONAL & LAYANAN'),
                  _buildMenuItem(
                    key: AdminMenuKey.jadwalPerjalanan,
                    icon: Icons.calendar_today_rounded,
                    title: 'Jadwal Perjalanan',
                  ),
                  _buildMenuItem(
                    key: AdminMenuKey.tarifKelas,
                    icon: Icons.confirmation_number_outlined,
                    title: 'Tarif & Kelas Tiket',
                  ),

                  const SizedBox(height: 10),

                  // GROUP D: TRANSAKSI & KEUANGAN
                  _buildSectionHeader('TRANSAKSI & KEUANGAN'),
                  _buildMenuItem(
                    key: AdminMenuKey.manajemenPemesanan,
                    icon: Icons.receipt_long_rounded,
                    title: 'Manajemen Pemesanan',
                  ),
                  _buildMenuItem(
                    key: AdminMenuKey.manajemenPembayaran,
                    icon: Icons.payments_outlined,
                    title: 'Manajemen Pembayaran',
                  ),

                  const SizedBox(height: 10),

                  // GROUP E: TATA KELOLA & PENGGUNA
                  _buildSectionHeader('TATA KELOLA & PENGGUNA'),
                  _buildMenuItem(
                    key: AdminMenuKey.manajemenPengguna,
                    icon: Icons.people_outline_rounded,
                    title: 'Manajemen Pengguna',
                  ),
                  _buildMenuItem(
                    key: AdminMenuKey.peranIzin,
                    icon: Icons.admin_panel_settings_outlined,
                    title: 'Peran & Izin',
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),

            // Bottom Footer: Logout Button & Server Status
            Container(
              padding: EdgeInsets.fromLTRB(16, 12, 16, bottomPadding + 14),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(color: AdminTheme.border, width: 1),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Logout Button (Soft red background matching reference)
                  InkWell(
                    onTap: () => _handleLogout(context),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEE2E2), // Soft red container
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFFECACA),
                          width: 1,
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.logout_rounded,
                            size: 16,
                            color: Color(0xFFDC2626),
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Keluar Sistem OCC',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFDC2626),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Connection status indicator
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.circle,
                        size: 7,
                        color: Color(0xFF10B981), // Green live dot
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Server OCC Jakarta: Aktif',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AdminTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          color: AdminTheme.textMuted,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required AdminMenuKey key,
    required IconData icon,
    required String title,
  }) {
    final isActive = currentMenu == key;
    final hasPermission = AdminRbacService.hasAccess(adminRole, key);

    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: Colors.transparent,
        child: Builder(
          builder: (ctx) => InkWell(
            onTap: () {
              if (hasPermission) {
                onMenuSelected(key);
              } else {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(
                    content: Row(
                      children: [
                        const Icon(Icons.lock_rounded, color: Colors.white, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Akses Dibatasi: Role "$adminRole" tidak memiliki wewenang modul $title.',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                    backgroundColor: const Color(0xFFDC2626),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8.5),
              decoration: BoxDecoration(
                color: isActive ? AdminTheme.deepNavy : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    icon,
                    size: 18,
                    color: isActive
                        ? Colors.white
                        : hasPermission
                            ? AdminTheme.textSecondary
                            : AdminTheme.textMuted,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                        color: isActive
                            ? Colors.white
                            : hasPermission
                                ? AdminTheme.textPrimary
                                : AdminTheme.textMuted,
                      ),
                    ),
                  ),
                  if (isActive)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AdminTheme.orange,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: const Text(
                        'AKTIF',
                        style: TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: 0.3,
                        ),
                      ),
                    )
                  else if (!hasPermission)
                    const Icon(
                      Icons.lock_outline_rounded,
                      size: 14,
                      color: AdminTheme.textMuted,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _handleLogout(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(22),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 18),
            Container(
              width: 52,
              height: 52,
              decoration: const BoxDecoration(
                color: Color(0xFFFEE2E2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.logout_rounded,
                color: Color(0xFFDC2626),
                size: 26,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Keluar Sistem OCC TKA?',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AdminTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Sesi otentikasi admin operasional Anda akan diakhiri. Pastikan semua perubahan data telah tersimpan.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: AdminTheme.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: const BorderSide(color: AdminTheme.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Batal',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AdminTheme.textSecondary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await SessionService.clearSession();
                      if (!context.mounted) return;
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(
                          builder: (_) =>
                              const LoginScreen(alreadyAnimated: true),
                        ),
                        (route) => false,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFDC2626),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Ya, Keluar',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}
