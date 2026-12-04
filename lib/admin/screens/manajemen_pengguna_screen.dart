import 'package:flutter/material.dart';

import '../theme/admin_theme.dart';
import '../widgets/admin_empty_state.dart';
import '../widgets/admin_filter_chips.dart';
import '../widgets/admin_search_bar.dart';
import '../widgets/admin_status_badge.dart';

/// Screen 9: Manajemen Pengguna (Terhubung ke tabel `public.users` Supabase)
/// Sinkron dengan akun Penumpang (Profil/KAIPay) dan Staf/Admin aplikasi.
class ManajemenPenggunaScreen extends StatefulWidget {
  const ManajemenPenggunaScreen({super.key});

  @override
  State<ManajemenPenggunaScreen> createState() =>
      _ManajemenPenggunaScreenState();
}

class _ManajemenPenggunaScreenState extends State<ManajemenPenggunaScreen> {
  final TextEditingController _searchCtrl = TextEditingController();

  bool _isLoading = true;
  String _selectedFilter = 'Semua';
  List<AdminUserAccountItem> _users = [];

  static const List<String> _filters = [
    'Semua',
    'Penumpang',
    'Admin & Staf',
    'Nonaktif',
  ];

  static const List<String> _roles = [
    'PASSENGER',
    'ADMIN',
    'SUPERVISOR',
    'KONDEKTUR',
    'FINANCE',
  ];

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    final list = await AdminService.getUsers();
    if (!mounted) return;
    setState(() {
      _users = list;
      _isLoading = false;
    });
  }

  List<AdminUserAccountItem> get _filteredUsers {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _users.where((u) {
      if (_selectedFilter == 'Penumpang' && u.isStaffOrAdmin) return false;
      if (_selectedFilter == 'Admin & Staf' && !u.isStaffOrAdmin) return false;
      if (_selectedFilter == 'Nonaktif' && u.isActive) return false;

      if (q.isEmpty) return true;
      return u.fullName.toLowerCase().contains(q) ||
          u.email.toLowerCase().contains(q) ||
          u.phone.toLowerCase().contains(q) ||
          u.role.toLowerCase().contains(q) ||
          (u.nik ?? '').toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _toggleActive(AdminUserAccountItem user, bool active) async {
    final res = await AdminService.updateUserAccount(
      id: user.id,
      isActive: active,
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
      await _loadUsers();
    }
  }

  Future<void> _deleteUser(AdminUserAccountItem user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Akun Pengguna'),
        content: Text(
          'Hapus akun ${user.fullName} (${user.email}) dari tabel public.users?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AdminTheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final res = await AdminService.deleteUserAccount(user.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message),
        backgroundColor: res.success ? AdminTheme.success : AdminTheme.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
    if (res.success) {
      await _loadUsers();
    }
  }

  void _showAddEditUserModal({AdminUserAccountItem? user}) {
    final isEdit = user != null;
    final nameCtrl = TextEditingController(text: user?.fullName ?? '');
    final emailCtrl = TextEditingController(text: user?.email ?? '');
    final phoneCtrl = TextEditingController(text: user?.phone ?? '');
    final passwordCtrl = TextEditingController();
    final balanceCtrl = TextEditingController(
      text: (user?.balance ?? 0).toString(),
    );

    String role = (user?.role ?? 'PASSENGER').toUpperCase();
    if (!_roles.contains(role)) role = 'PASSENGER';
    bool isActive = user?.isActive ?? true;
    bool saving = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            isEdit
                                ? 'Edit Akun • ${user.fullName}'
                                : 'Tambah Akun Baru (public.users)',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AdminTheme.textPrimary,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: nameCtrl,
                      decoration: AdminTheme.makeInputDecoration(
                        labelText: 'Nama Lengkap',
                        hintText: 'Contoh: Budi Santoso',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: emailCtrl,
                      enabled: !isEdit,
                      keyboardType: TextInputType.emailAddress,
                      decoration: AdminTheme.makeInputDecoration(
                        labelText: 'Email',
                        hintText: 'nama@email.com',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: AdminTheme.makeInputDecoration(
                        labelText: 'No. Handphone',
                        hintText: '0812xxxxxxxx',
                      ),
                    ),
                    if (!isEdit) ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: passwordCtrl,
                        obscureText: true,
                        decoration: AdminTheme.makeInputDecoration(
                          labelText: 'Password Awal',
                          hintText: 'Minimal 6 karakter',
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: role,
                      decoration: AdminTheme.makeInputDecoration(
                        labelText: 'Role Akun',
                      ),
                      items: _roles
                          .map(
                            (r) => DropdownMenuItem(value: r, child: Text(r)),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setModalState(() => role = v);
                      },
                    ),
                    if (isEdit) ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: balanceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: AdminTheme.makeInputDecoration(
                          labelText: 'Saldo KAIPay (Rp)',
                        ),
                      ),
                      const SizedBox(height: 6),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Status Akun Aktif',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        value: isActive,
                        activeThumbColor: AdminTheme.success,
                        onChanged: (v) => setModalState(() => isActive = v),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: AdminTheme.primaryButton,
                        onPressed: saving
                            ? null
                            : () async {
                                final fullName = nameCtrl.text.trim();
                                final email = emailCtrl.text.trim();
                                final phone = phoneCtrl.text.trim();

                                if (fullName.isEmpty || email.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Nama lengkap dan email wajib diisi.',
                                      ),
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                  return;
                                }
                                if (!isEdit &&
                                    passwordCtrl.text.trim().length < 6) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Password minimal 6 karakter.',
                                      ),
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                  return;
                                }

                                setModalState(() => saving = true);

                                final AdminMutationResult<AdminUserAccountItem>
                                    res;
                                if (isEdit) {
                                  res = await AdminService.updateUserAccount(
                                    id: user.id,
                                    fullName: fullName,
                                    phone: phone,
                                    role: role,
                                    isActive: isActive,
                                    balance:
                                        int.tryParse(balanceCtrl.text.trim()),
                                  );
                                } else {
                                  res = await AdminService.createUserAccount(
                                    fullName: fullName,
                                    email: email,
                                    phone: phone,
                                    password: passwordCtrl.text.trim(),
                                    role: role,
                                  );
                                }

                                if (!ctx.mounted) return;
                                setModalState(() => saving = false);

                                if (res.success) {
                                  Navigator.pop(ctx);
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(res.message),
                                        backgroundColor: AdminTheme.success,
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                    await _loadUsers();
                                  }
                                } else {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(
                                      content: Text(res.message),
                                      backgroundColor: AdminTheme.error,
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                }
                              },
                        child: Text(
                          saving
                              ? 'Menyimpan...'
                              : (isEdit
                                  ? 'Simpan Perubahan Akun'
                                  : 'Daftarkan ke Supabase'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredUsers;
    final passengerCount = _users.where((u) => !u.isStaffOrAdmin).length;
    final staffCount = _users.where((u) => u.isStaffOrAdmin).length;
    final activeCount = _users.where((u) => u.isActive).length;

    return RefreshIndicator(
      color: AdminTheme.orange,
      onRefresh: _loadUsers,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Manajemen Pengguna', style: AdminTheme.headingL),
                    SizedBox(height: 4),
                    Text(
                      'Terhubung ke tabel public.users (Penumpang, Admin, Staf & Saldo KAIPay)',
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
                onPressed: _loadUsers,
                icon: const Icon(Icons.refresh, color: AdminTheme.deepNavy),
              ),
              const SizedBox(width: 6),
              ElevatedButton.icon(
                style: AdminTheme.primaryButton,
                onPressed: () => _showAddEditUserModal(),
                icon: const Icon(Icons.person_add_outlined, size: 18),
                label: const Text('Tambah Akun'),
              ),
            ],
          ),
          const SizedBox(height: 16),

          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildStatCard(
                  'Total Akun',
                  '${_users.length}',
                  AdminTheme.deepNavy,
                ),
                const SizedBox(width: 10),
                _buildStatCard(
                  'Penumpang',
                  '$passengerCount',
                  const Color(0xFF0284C7),
                ),
                const SizedBox(width: 10),
                _buildStatCard(
                  'Admin & Staf',
                  '$staffCount',
                  AdminTheme.orange,
                ),
                const SizedBox(width: 10),
                _buildStatCard(
                  'Akun Aktif',
                  '$activeCount',
                  AdminTheme.success,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          AdminSearchBar(
            controller: _searchCtrl,
            hintText: 'Cari nama, email, no. HP, NIK, atau role...',
            padding: EdgeInsets.zero,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),

          AdminFilterChips(
            options: _filters,
            selected: _selectedFilter,
            padding: EdgeInsets.zero,
            onSelected: (v) => setState(() => _selectedFilter = v),
          ),
          const SizedBox(height: 16),

          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: CircularProgressIndicator(color: AdminTheme.orange),
              ),
            )
          else if (filtered.isEmpty)
            AdminEmptyState(
              title: 'Tidak Ada Akun Ditemukan',
              description:
                  'Belum ada pengguna pada public.users yang sesuai filter.',
              onReset: () {
                _searchCtrl.clear();
                setState(() => _selectedFilter = 'Semua');
              },
            )
          else
            ...filtered.map(_buildUserCard),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String val, Color accent) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: AdminTheme.elevatedCardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            val,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AdminTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserCard(AdminUserAccountItem user) {
    final initials = user.fullName.trim().isNotEmpty
        ? user.fullName
            .trim()
            .split(RegExp(r'\s+'))
            .take(2)
            .map((p) => p[0].toUpperCase())
            .join()
        : '?';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: AdminTheme.elevatedCardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: user.isStaffOrAdmin
                    ? AdminTheme.orange.withValues(alpha: 0.14)
                    : AdminTheme.deepNavy.withValues(alpha: 0.1),
                child: Text(
                  initials,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: user.isStaffOrAdmin
                        ? AdminTheme.orange
                        : AdminTheme.deepNavy,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            user.fullName,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AdminTheme.textPrimary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: user.isStaffOrAdmin
                                ? AdminTheme.orange.withValues(alpha: 0.12)
                                : AdminTheme.deepNavy.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            user.role,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: user.isStaffOrAdmin
                                  ? AdminTheme.orange
                                  : AdminTheme.deepNavy,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.email,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AdminTheme.textSecondary,
                      ),
                    ),
                    if (user.phone.isNotEmpty)
                      Text(
                        'HP: ${user.phone}${(user.nik ?? '').isNotEmpty ? ' • NIK: ${user.nik}' : ''}',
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
          const SizedBox(height: 12),
          Row(
            children: [
              AdminStatusBadge(
                status: user.isActive ? 'Aktif' : 'Non-aktif',
              ),
              const SizedBox(width: 10),
              Text(
                'Saldo: Rp ${AdminTheme.formatCurrency(user.balance.toDouble())}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AdminTheme.deepNavy,
                ),
              ),
              const Spacer(),
              Switch(
                value: user.isActive,
                activeThumbColor: AdminTheme.success,
                onChanged: (v) => _toggleActive(user, v),
              ),
              IconButton(
                tooltip: 'Edit Pengguna',
                onPressed: () => _showAddEditUserModal(user: user),
                icon: const Icon(
                  Icons.edit_outlined,
                  color: AdminTheme.deepNavy,
                  size: 20,
                ),
              ),
              IconButton(
                tooltip: 'Hapus Pengguna',
                onPressed: () => _deleteUser(user),
                icon: const Icon(
                  Icons.delete_outline,
                  color: AdminTheme.error,
                  size: 20,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
