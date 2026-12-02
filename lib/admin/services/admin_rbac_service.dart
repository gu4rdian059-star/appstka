import '../widgets/admin_drawer.dart';

/// Centralized Role-Based Access Control (RBAC) Service for TKA Operations.
/// Enforces permissions across all 10 modules for each administrative role.
abstract final class AdminRbacService {
  AdminRbacService._();

  static const String roleSuperAdmin = 'Super Admin / Master OCC';
  static const String roleSupervisor = 'Supervisor Stasiun & Boarding';
  static const String roleKondektur = 'Kondektur & Petugas POS';
  static const String roleFinance = 'Finance & Gateway Auditor';

  static const List<String> availableRoles = [
    roleSuperAdmin,
    roleSupervisor,
    roleKondektur,
    roleFinance,
  ];

  /// Returns true if [role] is authorized to access [menuKey].
  static bool hasAccess(String role, AdminMenuKey menuKey) {
    // Super Admin has unrestricted access to all 10 modules
    if (role.contains('Super Admin') || role.contains('Master OCC')) {
      return true;
    }

    switch (menuKey) {
      case AdminMenuKey.dashboardUtama:
        return true; // All roles can view central dashboard

      // Master Data
      case AdminMenuKey.dataKereta:
        return role == roleSuperAdmin;
      case AdminMenuKey.dataStasiun:
        return role == roleSuperAdmin || role == roleSupervisor;
      case AdminMenuKey.dataRute:
        return role == roleSuperAdmin;

      // Operasional & Layanan
      case AdminMenuKey.jadwalPerjalanan:
        return role == roleSuperAdmin ||
            role == roleSupervisor ||
            role == roleKondektur;
      case AdminMenuKey.tarifKelas:
        return role == roleSuperAdmin || role == roleFinance;

      // Transaksi & Keuangan
      case AdminMenuKey.manajemenPemesanan:
        return role == roleSuperAdmin ||
            role == roleSupervisor ||
            role == roleKondektur ||
            role == roleFinance;
      case AdminMenuKey.manajemenPembayaran:
        return role == roleSuperAdmin || role == roleFinance;

      // Tata Kelola & Pengguna
      case AdminMenuKey.manajemenPengguna:
        return role == roleSuperAdmin || role == roleSupervisor;
      case AdminMenuKey.peranIzin:
        return role == roleSuperAdmin;
    }
  }

  /// Returns explanation message when access is restricted
  static String getRestrictedMessage(String role, AdminMenuKey menuKey) {
    return 'Wewenang role "$role" tidak mencakup otorisasi untuk modul ini sesuai kebijakan RBAC Policy v2.4. Hubungi Super Admin OCC untuk eskalasi hak akses.';
  }
}
