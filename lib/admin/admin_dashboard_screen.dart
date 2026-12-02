import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme/admin_theme.dart';
import 'widgets/admin_app_bar.dart';
import 'widgets/admin_drawer.dart';
import 'widgets/admin_bottom_nav.dart';
import 'services/admin_rbac_service.dart';

// Import all 10 module screens
import 'screens/dashboard_utama_screen.dart';
import 'screens/data_kereta_screen.dart';
import 'screens/data_stasiun_screen.dart';
import 'screens/data_rute_screen.dart';
import 'screens/jadwal_perjalanan_screen.dart';
import 'screens/tarif_kelas_screen.dart';
import 'screens/manajemen_pemesanan_screen.dart';
import 'screens/manajemen_pembayaran_screen.dart';
import 'screens/manajemen_pengguna_screen.dart';
import 'screens/peran_izin_screen.dart';

/// Central Master Shell for TKA Operations Mobile Admin.
/// Houses the standardized Scaffold, Top Navigation Header, Navigation Drawer,
/// and Bottom Navigation bar, seamlessly switching between all 10 administrative modules.
class AdminDashboardScreen extends StatefulWidget {
  final String adminEmail;
  final String adminName;

  const AdminDashboardScreen({
    super.key,
    this.adminEmail = 'admin@tka.id',
    this.adminName = 'Achmad Fauzi, S.T.',
  });

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  AdminMenuKey _currentMenu = AdminMenuKey.dashboardUtama;
  String _adminRole = AdminRbacService.roleSuperAdmin;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  /// Maps bottom nav item index to corresponding AdminMenuKey
  int get _currentBottomNavIndex {
    switch (_currentMenu) {
      case AdminMenuKey.dashboardUtama:
        return 0;
      case AdminMenuKey.dataKereta:
      case AdminMenuKey.dataStasiun:
      case AdminMenuKey.dataRute:
      case AdminMenuKey.jadwalPerjalanan:
      case AdminMenuKey.tarifKelas:
        return 1;
      case AdminMenuKey.manajemenPemesanan:
        return 2;
      case AdminMenuKey.manajemenPembayaran:
        return 3;
      case AdminMenuKey.manajemenPengguna:
      case AdminMenuKey.peranIzin:
        return 4;
    }
  }

  void _onBottomNavIndexChanged(int index) {
    AdminMenuKey targetKey;
    switch (index) {
      case 0:
        targetKey = AdminMenuKey.dashboardUtama;
        break;
      case 1:
        targetKey = _adminRole == AdminRbacService.roleKondektur
            ? AdminMenuKey.jadwalPerjalanan
            : AdminMenuKey.dataKereta;
        break;
      case 2:
        targetKey = AdminMenuKey.manajemenPemesanan;
        break;
      case 3:
        targetKey = AdminMenuKey.manajemenPembayaran;
        break;
      default:
        targetKey = AdminMenuKey.dashboardUtama;
    }

    if (!AdminRbacService.hasAccess(_adminRole, targetKey)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Akses Dibatasi: Role "$_adminRole" tidak memiliki wewenang untuk menu ini.',
            style: const TextStyle(fontSize: 12),
          ),
          backgroundColor: const Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() {
      _currentMenu = targetKey;
    });
  }

  void _onMenuSelected(AdminMenuKey menuKey) {
    if (!AdminRbacService.hasAccess(_adminRole, menuKey)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Akses Dibatasi: Role "$_adminRole" tidak memiliki wewenang untuk menu ini.',
            style: const TextStyle(fontSize: 12),
          ),
          backgroundColor: const Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() {
      _currentMenu = menuKey;
    });
    Navigator.of(context).maybePop(); // Close drawer
  }

  void _showRoleSwitcherSheet() {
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Simulasi Pengujian Role RBAC',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: AdminTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Pilih role admin untuk menguji pembatasan wewenang dan modul:',
              style: TextStyle(fontSize: 11.5, color: AdminTheme.textSecondary),
            ),
            const SizedBox(height: 14),
            ...AdminRbacService.availableRoles.map((role) {
              final isSelected = _adminRole == role;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AdminTheme.deepNavy.withValues(alpha: 0.08)
                      : AdminTheme.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected ? AdminTheme.deepNavy : AdminTheme.border,
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: ListTile(
                  dense: true,
                  title: Text(
                    role,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                      color: isSelected ? AdminTheme.deepNavy : AdminTheme.textPrimary,
                    ),
                  ),
                  trailing: isSelected
                      ? const Icon(Icons.check_circle_rounded,
                          color: AdminTheme.deepNavy, size: 20)
                      : null,
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() {
                      _adminRole = role;
                      // If current menu is unauthorized for newly chosen role, redirect to dashboard
                      if (!AdminRbacService.hasAccess(_adminRole, _currentMenu)) {
                        _currentMenu = AdminMenuKey.dashboardUtama;
                      }
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Beralih ke role: $role'),
                        backgroundColor: AdminTheme.deepNavy,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  /// Title & badge metadata for the standardized AdminAppBar
  ({String title, String? badge, Color? badgeColor}) get _currentAppBarMeta {
    switch (_currentMenu) {
      case AdminMenuKey.dashboardUtama:
        return (
          title: 'Dashboard Overview',
          badge: 'OCC ONLINE',
          badgeColor: const Color(0xFF10B981),
        );
      case AdminMenuKey.dataKereta:
        return (
          title: 'Manajemen Data Kereta',
          badge: 'FLEET CONTROL',
          badgeColor: AdminTheme.orange,
        );
      case AdminMenuKey.dataStasiun:
        return (
          title: 'Manajemen Data Stasiun',
          badge: 'STATION DB',
          badgeColor: const Color(0xFF10B981),
        );
      case AdminMenuKey.dataRute:
        return (
          title: 'Data Rute & Koridor',
          badge: 'GAPEKA',
          badgeColor: AdminTheme.deepNavy,
        );
      case AdminMenuKey.jadwalPerjalanan:
        return (
          title: 'Jadwal Perjalanan KA',
          badge: 'REALTIME',
          badgeColor: const Color(0xFF10B981),
        );
      case AdminMenuKey.tarifKelas:
        return (
          title: 'Tarif & Kelas Tiket',
          badge: 'PM 64',
          badgeColor: AdminTheme.orange,
        );
      case AdminMenuKey.manajemenPemesanan:
        return (
          title: 'Manajemen Pemesanan',
          badge: 'RESERVASI',
          badgeColor: const Color(0xFF10B981),
        );
      case AdminMenuKey.manajemenPembayaran:
        return (
          title: 'Manajemen Pembayaran',
          badge: 'SETTLEMENT',
          badgeColor: const Color(0xFF10B981),
        );
      case AdminMenuKey.manajemenPengguna:
        return (
          title: 'Manajemen Pengguna',
          badge: 'RBAC ACTIVE',
          badgeColor: AdminTheme.deepNavy,
        );
      case AdminMenuKey.peranIzin:
        return (
          title: 'Peran & Izin Akses',
          badge: 'POLICY v2.4',
          badgeColor: AdminTheme.deepNavy,
        );
    }
  }

  /// Opens the "Lainnya" quick modular bottom sheet
  void _openMoreNavigationSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Modul & Layanan TKA Operations',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: AdminTheme.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Akses cepat ke seluruh menu operasional dan tata kelola sistem',
              style: TextStyle(
                fontSize: 11,
                color: AdminTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 16),

            // Grid of all 10 Modules
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.95,
              children: [
                _buildQuickGridItem(
                  ctx: ctx,
                  key: AdminMenuKey.dashboardUtama,
                  icon: Icons.dashboard_rounded,
                  label: 'Dashboard\nUtama',
                ),
                _buildQuickGridItem(
                  ctx: ctx,
                  key: AdminMenuKey.dataKereta,
                  icon: Icons.train_rounded,
                  label: 'Data Kereta\nArmada',
                ),
                _buildQuickGridItem(
                  ctx: ctx,
                  key: AdminMenuKey.dataStasiun,
                  icon: Icons.domain_rounded,
                  label: 'Data Stasiun\n& Daop',
                ),
                _buildQuickGridItem(
                  ctx: ctx,
                  key: AdminMenuKey.dataRute,
                  icon: Icons.alt_route_rounded,
                  label: 'Data Rute &\nKoridor',
                ),
                _buildQuickGridItem(
                  ctx: ctx,
                  key: AdminMenuKey.jadwalPerjalanan,
                  icon: Icons.schedule_rounded,
                  label: 'Jadwal\nPerjalanan',
                ),
                _buildQuickGridItem(
                  ctx: ctx,
                  key: AdminMenuKey.tarifKelas,
                  icon: Icons.confirmation_number_outlined,
                  label: 'Tarif & Kelas\nTiket',
                ),
                _buildQuickGridItem(
                  ctx: ctx,
                  key: AdminMenuKey.manajemenPemesanan,
                  icon: Icons.receipt_long_rounded,
                  label: 'Manajemen\nPemesanan',
                ),
                _buildQuickGridItem(
                  ctx: ctx,
                  key: AdminMenuKey.manajemenPembayaran,
                  icon: Icons.payments_rounded,
                  label: 'Manajemen\nPembayaran',
                ),
                _buildQuickGridItem(
                  ctx: ctx,
                  key: AdminMenuKey.manajemenPengguna,
                  icon: Icons.people_outline_rounded,
                  label: 'Manajemen\nPengguna',
                ),
                _buildQuickGridItem(
                  ctx: ctx,
                  key: AdminMenuKey.peranIzin,
                  icon: Icons.admin_panel_settings_outlined,
                  label: 'Peran & Izin\n(RBAC)',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickGridItem({
    required BuildContext ctx,
    required AdminMenuKey key,
    required IconData icon,
    required String label,
  }) {
    final isActive = _currentMenu == key;
    final hasAccess = AdminRbacService.hasAccess(_adminRole, key);

    return InkWell(
      onTap: () {
        Navigator.pop(ctx);
        if (!hasAccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Akses Dibatasi: Role "$_adminRole" tidak memiliki izin untuk modul ini.',
                style: const TextStyle(fontSize: 12),
              ),
              backgroundColor: const Color(0xFFDC2626),
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }
        setState(() {
          _currentMenu = key;
        });
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: isActive
              ? AdminTheme.deepNavy
              : hasAccess
                  ? AdminTheme.background
                  : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isActive ? AdminTheme.deepNavy : AdminTheme.border,
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Icon(
                  icon,
                  size: 24,
                  color: isActive
                      ? Colors.white
                      : hasAccess
                          ? AdminTheme.deepNavy
                          : AdminTheme.textMuted,
                ),
                if (!hasAccess)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.lock_rounded,
                        size: 11,
                        color: AdminTheme.textMuted,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isActive ? FontWeight.w800 : FontWeight.w700,
                color: isActive
                    ? Colors.white
                    : hasAccess
                        ? AdminTheme.textPrimary
                        : AdminTheme.textMuted,
                height: 1.15,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final meta = _currentAppBarMeta;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: AdminTheme.background,
        drawer: AdminDrawer(
          currentMenu: _currentMenu,
          onMenuSelected: _onMenuSelected,
          adminName: widget.adminName,
          adminRole: _adminRole,
        ),
        appBar: AdminAppBar(
          title: meta.title,
          statusBadgeText: meta.badge,
          statusBadgeColor: meta.badgeColor,
          showBackButton: false,
          onMenuTap: () => _scaffoldKey.currentState?.openDrawer(),
          onAvatarTap: _showRoleSwitcherSheet,
        ),
        body: _buildCurrentScreen(),
        bottomNavigationBar: AdminBottomNav(
          currentIndex: _currentBottomNavIndex,
          onIndexChanged: _onBottomNavIndexChanged,
          onMoreTap: _openMoreNavigationSheet,
        ),
      ),
    );
  }

  Widget _buildCurrentScreen() {
    switch (_currentMenu) {
      case AdminMenuKey.dashboardUtama:
        return DashboardUtamaScreen(
          onNavigateMenu: (key) => setState(() => _currentMenu = key),
        );
      case AdminMenuKey.dataKereta:
        return const DataKeretaScreen();
      case AdminMenuKey.dataStasiun:
        return const DataStasiunScreen();
      case AdminMenuKey.dataRute:
        return const DataRuteScreen();
      case AdminMenuKey.jadwalPerjalanan:
        return const JadwalPerjalananScreen();
      case AdminMenuKey.tarifKelas:
        return const TarifKelasScreen();
      case AdminMenuKey.manajemenPemesanan:
        return const ManajemenPemesananScreen();
      case AdminMenuKey.manajemenPembayaran:
        return const ManajemenPembayaranScreen();
      case AdminMenuKey.manajemenPengguna:
        return const ManajemenPenggunaScreen();
      case AdminMenuKey.peranIzin:
        return const PeranIzinScreen();
    }
  }
}
