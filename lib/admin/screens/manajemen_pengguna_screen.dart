import 'package:flutter/material.dart';
import '../theme/admin_theme.dart';
import '../widgets/admin_search_bar.dart';
import '../widgets/admin_filter_chips.dart';
import '../widgets/admin_empty_state.dart';

/// Screen 9: Manajemen Pengguna & Staf (Sistem Kontrol Akses & RBAC)
class ManajemenPenggunaScreen extends StatefulWidget {
  const ManajemenPenggunaScreen({super.key});

  @override
  State<ManajemenPenggunaScreen> createState() =>
      _ManajemenPenggunaScreenState();
}

class _ManajemenPenggunaScreenState extends State<ManajemenPenggunaScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedRoleFilter = 'Semua (124)';

  final List<String> _roleFilters = [
    'Semua (124)',
    'Super Admin (4)',
    'Petugas Stasiun (48)',
    'Kondektur (36)',
    'Finance (12)',
  ];

  final List<Map<String, dynamic>> _users = [
    {
      'name': 'Achmad Fauzi, S.T.',
      'nip': 'TKA-OPS-89419',
      'role': 'SUPER ADMIN',
      'roleCategory': 'Super Admin (4)',
      'dept': 'Pusat Operasi & Kendali (OCC) • Gambir',
      'email': 'a.fauzi@tka.co.id',
      'twoFactor': '2FA Aktif (Hardware Token)',
      'lastActive': '10 mnt lalu • 10.24.1.8',
      'isLocked': false,
      'avatarInitials': 'AF',
    },
    {
      'name': 'Dewi Anggraini, S.Kom.',
      'nip': 'TKA-FIN-44021',
      'role': 'ADMIN KEUANGAN',
      'roleCategory': 'Finance (12)',
      'dept': 'Divisi Rekonsiliasi & Settlement • Kantor Pusat',
      'email': 'dewi.anggraini@tka.co.id',
      'twoFactor': '2FA Aktif (Authenticator)',
      'lastActive': 'Hari ini, 08:15 WIB',
      'isLocked': false,
      'avatarInitials': 'DA',
    },
    {
      'name': 'Bambang Sudiro',
      'nip': 'TKA-STA-11042',
      'role': 'SPV GATE & STASIUN',
      'roleCategory': 'Petugas Stasiun (48)',
      'dept': 'Stasiun Gambir (GMR) • DAOP 1',
      'email': 'bambang.s@tka.co.id',
      'twoFactor': '2FA Aktif (SMS OTP)',
      'lastActive': 'Shift Pagi (06:00 WIB)',
      'isLocked': false,
      'avatarInitials': 'BS',
    },
    {
      'name': 'Rian Hidayat',
      'nip': 'TKA-OPS-30914',
      'role': 'PETUGAS BOARDING / POS',
      'roleCategory': 'Petugas Stasiun (48)',
      'dept': 'Turnstile Gate 2 • Stasiun Gambir',
      'email': 'rian.h@tka.co.id',
      'twoFactor': 'Nonaktif (Perlu Setup 2FA)',
      'lastActive': 'Reset Sandi Diperlukan',
      'isLocked': true,
      'avatarInitials': 'RH',
    },
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showAddUserModal() {
    final nameCtrl = TextEditingController();
    final nipCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final deptCtrl = TextEditingController();
    String selectedRole = 'Petugas Stasiun';
    String? errorMsg;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            left: 20,
            right: 20,
            top: 20,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SingleChildScrollView(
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
                Text(
                  'Tambah Pengguna / Staf Baru',
                  style: AdminTheme.headingL,
                ),
                if (errorMsg != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline_rounded,
                            color: Color(0xFFDC2626), size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            errorMsg!,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFFDC2626),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                _buildField('Nama Lengkap & Gelar *', nameCtrl, 'Misal: Budi Santoso, S.T.'),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _buildField('NIP Karyawan *', nipCtrl, 'TKA-OPS-99214')),
                    const SizedBox(width: 10),
                    Expanded(child: _buildField('Email Resmi (@tka.co.id) *', emailCtrl, 'budi.s@tka.co.id')),
                  ],
                ),
                const SizedBox(height: 10),
                _buildField('Unit Kerja / Stasiun Penempatan', deptCtrl, 'Stasiun Gambir • DAOP 1'),
                const SizedBox(height: 14),
                const Text(
                  'Peran & Hak Akses (RBAC)',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    'Super Admin',
                    'Petugas Stasiun',
                    'Kondektur On-Train',
                    'Finance & Audit'
                  ].map((r) {
                    final sel = selectedRole == r;
                    return ChoiceChip(
                      label: Text(r),
                      selected: sel,
                      onSelected: (_) => setModalState(() => selectedRole = r),
                      selectedColor: AdminTheme.deepNavy,
                      labelStyle: TextStyle(
                        fontSize: 11,
                        color: sel ? Colors.white : AdminTheme.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: AdminTheme.outlinedButton,
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          final name = nameCtrl.text.trim();
                          final nip = nipCtrl.text.trim().toUpperCase();
                          final email = emailCtrl.text.trim();

                          if (name.length < 3) {
                            setModalState(() => errorMsg = 'Nama lengkap minimal 3 karakter!');
                            return;
                          }
                          if (nip.isEmpty) {
                            setModalState(() => errorMsg = 'NIP Karyawan wajib diisi!');
                            return;
                          }
                          if (!email.contains('@')) {
                            setModalState(() => errorMsg = 'Format email resmi tidak valid!');
                            return;
                          }

                          // Check duplicate NIP
                          if (_users.any((u) => u['nip'].toString().toUpperCase() == nip)) {
                            setModalState(() => errorMsg = 'NIP "$nip" sudah terdaftar pada staf lain!');
                            return;
                          }

                          Navigator.pop(ctx);
                          setState(() {
                            final initials = name.split(' ').map((e) => e.isNotEmpty ? e[0] : '').take(2).join().toUpperCase();
                            _users.insert(0, {
                              'name': name,
                              'nip': nip,
                              'role': selectedRole.toUpperCase(),
                              'roleCategory': selectedRole.contains('Super')
                                  ? 'Super Admin (4)'
                                  : selectedRole.contains('Stasiun')
                                      ? 'Petugas Stasiun (48)'
                                      : selectedRole.contains('Kondektur')
                                          ? 'Kondektur (36)'
                                          : 'Finance (12)',
                              'dept': deptCtrl.text.trim().isNotEmpty
                                  ? deptCtrl.text.trim()
                                  : 'Kantor Operasi Terpadu',
                              'email': email,
                              'twoFactor': '2FA Aktif (Pending Auth)',
                              'lastActive': 'Baru saja didaftarkan',
                              'isLocked': false,
                              'avatarInitials': initials.isNotEmpty ? initials : 'ST',
                            });
                          });

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Pengguna $name berhasil didaftarkan dengan verifikasi 2FA',
                              ),
                              backgroundColor: AdminTheme.deepNavy,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        style: AdminTheme.primaryButton,
                        child: const Text('Daftarkan Staf'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildField(String label, TextEditingController ctrl, String hint) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 5),
        TextField(
          controller: ctrl,
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
          decoration: AdminTheme.makeInputDecoration(hintText: hint),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchCtrl.text.toLowerCase();
    final filtered = _users.where((u) {
      final matchesSearch = u['name'].toString().toLowerCase().contains(query) ||
          u['nip'].toString().toLowerCase().contains(query) ||
          u['email'].toString().toLowerCase().contains(query) ||
          u['role'].toString().toLowerCase().contains(query);
      if (!matchesSearch) return false;
      if (_selectedRoleFilter.startsWith('Semua')) return true;
      return u['roleCategory'] == _selectedRoleFilter;
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
      children: [
        // Subheader Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: Color(0xFF10B981),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  'SISTEM KONTROL AKSES & RBAC',
                  style: TextStyle(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w800,
                    color: AdminTheme.textSecondary,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
            const Text(
              'Audit Log 2FA Aktif',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: Color(0xFF10B981),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Manajemen Pengguna & Staf',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: AdminTheme.textPrimary,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Kelola akun staf operasional, loket, kondektur & admin',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: AdminTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            ElevatedButton.icon(
              onPressed: _showAddUserModal,
              icon: const Icon(Icons.person_add_rounded, size: 14),
              label: const Text(
                'Tambah User',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AdminTheme.deepNavy,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // KPI Counters Strip (Total Staf Aktif 124, Status Akses 6 Peran)
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: AdminTheme.elevatedCardDecoration,
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TOTAL STAF AKTIF',
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                        color: AdminTheme.textMuted,
                        letterSpacing: 0.5,
                      ),
                    ),
                    SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          '124 Akun',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: AdminTheme.textPrimary,
                          ),
                        ),
                        SizedBox(width: 6),
                        Text(
                          '98.4% 2FA',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF10B981),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: AdminTheme.elevatedCardDecoration,
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'STATUS AKSES',
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                        color: AdminTheme.textMuted,
                        letterSpacing: 0.5,
                      ),
                    ),
                    SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          '6 Peran (Role)',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: AdminTheme.textPrimary,
                          ),
                        ),
                        SizedBox(width: 6),
                        Text(
                          '0 Anomali',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF10B981),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // Search Bar
        AdminSearchBar(
          controller: _searchCtrl,
          hintText: 'Cari nama staf, NIP, atau email...',
          padding: EdgeInsets.zero,
          onChanged: (_) => setState(() {}),
        ),

        const SizedBox(height: 10),

        // Role Filter Pills
        AdminFilterChips(
          options: _roleFilters,
          selected: _selectedRoleFilter,
          padding: EdgeInsets.zero,
          onSelected: (val) => setState(() => _selectedRoleFilter = val),
        ),

        const SizedBox(height: 14),

        // User Cards List or Empty State
        if (filtered.isEmpty)
          AdminEmptyState(
            title: 'Pengguna Tidak Ditemukan',
            description:
                'Tidak ada staf atau akun pengguna yang cocok dengan kata kunci "${_searchCtrl.text}" atau role yang dipilih.',
            onReset: () {
              setState(() {
                _searchCtrl.clear();
                _selectedRoleFilter = 'Semua (124)';
              });
            },
          )
        else
          ...filtered.map((user) => _buildUserCard(user)),
      ],
    );
  }

  Widget _buildUserCard(Map<String, dynamic> u) {
    final bool isLocked = u['isLocked'] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: AdminTheme.elevatedCardDecoration,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Avatar + Name + NIP + Role Pill + 3 Dots
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: isLocked ? const Color(0xFFFEE2E2) : AdminTheme.deepNavy,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  u['avatarInitials'],
                  style: TextStyle(
                    color: isLocked ? const Color(0xFFDC2626) : Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            u['name'],
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: AdminTheme.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: isLocked
                                ? const Color(0xFFFEE2E2)
                                : AdminTheme.deepNavy.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            u['role'],
                            style: TextStyle(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w800,
                              color: isLocked
                                  ? const Color(0xFFDC2626)
                                  : AdminTheme.deepNavy,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'NIP: ${u['nip']}',
                      style: const TextStyle(
                        fontSize: 10,
                        color: AdminTheme.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (isLocked)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'Terkunci',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFDC2626),
                    ),
                  ),
                )
              else
                IconButton(
                  icon: const Icon(Icons.more_vert_rounded, size: 16),
                  color: AdminTheme.textMuted,
                  visualDensity: VisualDensity.compact,
                  onPressed: () {},
                ),
            ],
          ),

          const SizedBox(height: 10),

          // Department & Email Info
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AdminTheme.background,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.business_outlined, size: 12, color: AdminTheme.textMuted),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        u['dept'],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: AdminTheme.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    const Icon(Icons.alternate_email_rounded, size: 12, color: AdminTheme.textMuted),
                    const SizedBox(width: 5),
                    Text(
                      u['email'],
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: AdminTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // 2FA Security Pill & Last Active
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                decoration: BoxDecoration(
                  color: isLocked
                      ? const Color(0xFFFEE2E2)
                      : const Color(0x1F10B981),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Row(
                  children: [
                    Icon(
                      isLocked ? Icons.lock_outline_rounded : Icons.security_rounded,
                      size: 11,
                      color: isLocked ? const Color(0xFFDC2626) : const Color(0xFF10B981),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      u['twoFactor'],
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: isLocked ? const Color(0xFFDC2626) : const Color(0xFF10B981),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                u['lastActive'],
                style: const TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w500,
                  color: AdminTheme.textMuted,
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Action Buttons
          if (isLocked)
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (dCtx) => AlertDialog(
                          title: const Text('Buka Akses Akun?', style: AdminTheme.headingL),
                          content: Text('Buka blokir akun ${u['name']} (${u['nip']}) dan pulihkan hak akses operasional?'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(dCtx),
                              child: const Text('Batal'),
                            ),
                            ElevatedButton(
                              onPressed: () {
                                Navigator.pop(dCtx);
                                setState(() {
                                  u['isLocked'] = false;
                                  u['twoFactor'] = '2FA Aktif (Authenticator)';
                                  u['lastActive'] = 'Baru saja diaktifkan';
                                });
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Akses akun ${u['name']} berhasil dibuka kembali'),
                                    backgroundColor: AdminTheme.deepNavy,
                                  ),
                                );
                              },
                              style: AdminTheme.primaryButton,
                              child: const Text('Ya, Buka Akses'),
                            ),
                          ],
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AdminTheme.orange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Buka Akses',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (dCtx) => AlertDialog(
                          title: const Text('Reset PIN & 2FA?', style: AdminTheme.headingL),
                          content: Text('Tautan pengaturan ulang PIN & 2FA akan dikirim ke ${u['email']}. Lanjutkan?'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(dCtx),
                              child: const Text('Batal'),
                            ),
                            ElevatedButton(
                              onPressed: () {
                                Navigator.pop(dCtx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Link reset PIN & 2FA berhasil dikirim ke ${u['email']}'),
                                    backgroundColor: AdminTheme.deepNavy,
                                  ),
                                );
                              },
                              style: AdminTheme.primaryButton,
                              child: const Text('Kirim Link'),
                            ),
                          ],
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      side: const BorderSide(color: AdminTheme.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Reset PIN',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            )
          else
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Detail log akses wewenang ${u['name']} termuat'),
                        ),
                      );
                    },
                    icon: const Icon(Icons.shield_outlined, size: 12),
                    label: const Text(
                      'Detail Akses',
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      side: const BorderSide(color: AdminTheme.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Form edit peran ${u['name']} terbuka'),
                          backgroundColor: AdminTheme.deepNavy,
                        ),
                      );
                    },
                    icon: const Icon(Icons.edit_outlined, size: 12),
                    label: const Text(
                      'Edit Peran',
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AdminTheme.deepNavy,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
