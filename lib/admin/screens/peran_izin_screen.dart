import 'package:flutter/material.dart';

import '../services/admin_rbac_service.dart';
import '../theme/admin_theme.dart';
import '../widgets/admin_drawer.dart';
import '../widgets/admin_empty_state.dart';

/// Screen 10: Peran & Izin (RBAC + Distribusi Role di `public.users` + Audit Log `public.admin_audit_logs`)
class PeranIzinScreen extends StatefulWidget {
  const PeranIzinScreen({super.key});

  @override
  State<PeranIzinScreen> createState() => _PeranIzinScreenState();
}

class _PeranIzinScreenState extends State<PeranIzinScreen> {
  bool _isLoading = true;
  String _selectedRbacRole = AdminRbacService.availableRoles.first;

  List<AdminUserAccountItem> _users = [];
  List<AdminAuditLogItem> _auditLogs = [];

  static const List<String> _dbRoles = [
    'ADMIN',
    'SUPERVISOR',
    'KONDEKTUR',
    'FINANCE',
    'PASSENGER',
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    final results = await Future.wait([
      AdminService.getUsers(),
      AdminService.getAuditLogs(limit: 25),
    ]);
    if (!mounted) return;
    setState(() {
      _users = results[0] as List<AdminUserAccountItem>;
      _auditLogs = results[1] as List<AdminAuditLogItem>;
      _isLoading = false;
    });
  }

  Future<void> _changeUserRole(
    AdminUserAccountItem user,
    String newRole,
  ) async {
    if (user.role.toUpperCase() == newRole) return;
    final res = await AdminService.updateUserAccount(
      id: user.id,
      role: newRole,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message),
        backgroundColor: res.success ? AdminTheme.success : AdminTheme.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
    if (res.success) {
      await _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final staffUsers = _users.where((u) => u.isStaffOrAdmin).toList();
    final passengerCount = _users.where((u) => !u.isStaffOrAdmin).length;

    return RefreshIndicator(
      color: AdminTheme.orange,
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Peran & Izin (RBAC)', style: AdminTheme.headingL),
                    SizedBox(height: 4),
                    Text(
                      'Hak akses modul Admin, penetapan role public.users & riwayat public.admin_audit_logs',
                      style: TextStyle(
                        fontSize: 13,
                        color: AdminTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Muat ulang',
                onPressed: _loadData,
                icon: const Icon(Icons.refresh, color: AdminTheme.deepNavy),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Live role distribution from public.users
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ..._dbRoles.where((r) => r != 'PASSENGER').map((r) {
                  final count = _users
                      .where((u) => u.role.toUpperCase() == r)
                      .length;
                  return Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: _buildRoleChipCard(r, count, AdminTheme.deepNavy),
                  );
                }),
                _buildRoleChipCard(
                  'PASSENGER',
                  passengerCount,
                  AdminTheme.success,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Interactive RBAC Permission Matrix
          Container(
            padding: const EdgeInsets.all(16),
            decoration: AdminTheme.elevatedCardDecoration,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Matriks Hak Akses Modul Admin',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AdminTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Pilih profil jabatan untuk melihat modul yang dapat diakses.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AdminTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _selectedRbacRole,
                  isExpanded: true,
                  decoration: AdminTheme.makeInputDecoration(
                    labelText: 'Profil Role Operasional',
                  ),
                  items: AdminRbacService.availableRoles
                      .map(
                        (r) => DropdownMenuItem(value: r, child: Text(r)),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedRbacRole = v);
                  },
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: AdminMenuKey.values.map((menu) {
                    final allowed = AdminRbacService.hasAccess(
                      _selectedRbacRole,
                      menu,
                    );
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: allowed
                            ? AdminTheme.success.withValues(alpha: 0.1)
                            : AdminTheme.background,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: allowed
                              ? AdminTheme.success.withValues(alpha: 0.4)
                              : AdminTheme.border,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            allowed ? Icons.check_circle : Icons.block,
                            size: 14,
                            color: allowed
                                ? AdminTheme.success
                                : AdminTheme.textMuted,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            menu.name,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: allowed
                                  ? AdminTheme.textPrimary
                                  : AdminTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Staff accounts from public.users
          const Text(
            'Daftar Akun Admin & Petugas (public.users)',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AdminTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: CircularProgressIndicator(color: AdminTheme.orange),
              ),
            )
          else if (staffUsers.isEmpty)
            const AdminEmptyState(
              title: 'Belum Ada Akun Staf',
              description:
                  'Tambahkan role ADMIN / SUPERVISOR / KONDEKTUR / FINANCE melalui Manajemen Pengguna.',
            )
          else
            ...staffUsers.map(
              (u) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: AdminTheme.elevatedCardDecoration,
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor:
                          AdminTheme.deepNavy.withValues(alpha: 0.1),
                      child: const Icon(
                        Icons.verified_user_outlined,
                        color: AdminTheme.deepNavy,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            u.fullName,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AdminTheme.textPrimary,
                            ),
                          ),
                          Text(
                            u.email,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AdminTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    DropdownButton<String>(
                      value: _dbRoles.contains(u.role.toUpperCase())
                          ? u.role.toUpperCase()
                          : 'ADMIN',
                      underline: const SizedBox.shrink(),
                      items: _dbRoles
                          .map(
                            (r) => DropdownMenuItem(
                              value: r,
                              child: Text(
                                r,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (newRole) {
                        if (newRole != null) {
                          _changeUserRole(u, newRole);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 20),
          const Text(
            'Audit Log Aktivitas Admin (public.admin_audit_logs)',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AdminTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          if (!_isLoading && _auditLogs.isEmpty)
            const AdminEmptyState(
              title: 'Belum Ada Riwayat Audit',
              description:
                  'Setiap aktivitas CRUD Admin akan tercatat otomatis ke tabel admin_audit_logs.',
            )
          else
            ..._auditLogs.map(
              (log) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: AdminTheme.elevatedCardDecoration,
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AdminTheme.orange.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        log.action,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: AdminTheme.orange,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${log.entityType} • ${log.entityLabel}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AdminTheme.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '${log.adminEmail} • ${AdminTheme.formatDateTime(log.createdAt)}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AdminTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRoleChipCard(String roleName, int count, Color accent) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: AdminTheme.elevatedCardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$count',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            roleName,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AdminTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
