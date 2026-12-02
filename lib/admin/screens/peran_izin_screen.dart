import 'package:flutter/material.dart';
import '../theme/admin_theme.dart';
import '../widgets/admin_search_bar.dart';
import '../widgets/admin_filter_chips.dart';
import '../widgets/admin_empty_state.dart';

/// Screen 10: Peran & Izin (Role-Based Access Control / RBAC)
class PeranIzinScreen extends StatefulWidget {
  const PeranIzinScreen({super.key});

  @override
  State<PeranIzinScreen> createState() => _PeranIzinScreenState();
}

class _PeranIzinScreenState extends State<PeranIzinScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedCategory = 'Semua Peran (6)';

  final List<String> _categoryFilters = [
    'Semua Peran (6)',
    'Operasional',
    'Finansial',
    'On-Train',
    'IT & Master',
  ];

  final List<Map<String, dynamic>> _roles = [
    {
      'title': 'Super Admin / Master OCC',
      'categoryBadge': 'SYSTEM CORE',
      'isLocked': true,
      'description':
          'Akses penuh ke seluruh konfigurasi database, API gateway, manajemen pengguna, dan override sistem darurat kereta api.',
      'assignedStaff': '4 Staf Ditugaskan',
      'moduleCoverage': '24/24 Modul',
      'chips': [
        'Full Root',
        'Bypass Gate',
        'Refund Approval',
        'Database Write',
      ],
      'category': 'IT & Master',
    },
    {
      'title': 'Supervisor Stasiun & Boarding',
      'categoryBadge': 'OPERASIONAL',
      'isLocked': false,
      'description':
          'Validasi boarding gate, kontrol status kelolosan peron, dan penanganan kendala tiket penumpang langsung di stasiun.',
      'assignedStaff': '48 Staf Lapangan',
      'moduleCoverage': '14 Modul Izin',
      'chips': [
        'Scan QR Boarding',
        'Manifest Read',
        'Manual Check-in',
        'Warta Dinas',
      ],
      'category': 'Operasional',
    },
    {
      'title': 'Kondektur & Petugas POS',
      'categoryBadge': 'ON-TRAIN',
      'isLocked': false,
      'description':
          'Inspeksi tiket on-board perjalanan kereta, cek ketersediaan kursi real-time, dan pelaporan rute perjalanan kereta api.',
      'assignedStaff': '52 Staf Ditugaskan',
      'moduleCoverage': '8 Modul Izin',
      'chips': [
        'Pemeriksaan On-board',
        'Seat Map Real-time',
        'Lapor Kasus Pax',
      ],
      'category': 'On-Train',
    },
    {
      'title': 'Finance & Gateway Auditor',
      'categoryBadge': 'FINANCE',
      'isLocked': false,
      'description':
          'Pemantauan arus mutasi pembayaran, rekonsiliasi HOK, approval refund tiket, dan export laporan keuangan.',
      'assignedStaff': '12 Staf Ditugaskan',
      'moduleCoverage': '10 Modul Izin',
      'chips': [
        'Ledger Read',
        'Refund Approval',
        'Settlement Gateway',
        'Audit Log',
      ],
      'category': 'Finansial',
    },
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showPermissionMatrixModal(Map<String, dynamic> role) {
    final Map<String, bool> permissionStates = {
      'Lihat Jadwal Perjalanan KA': true,
      'Ubah Status & Keterlambatan': role['title'] != 'Finance & Gateway Auditor',
      'Bypass Gate Turnstile Boarding': role['title'].toString().contains('Super Admin'),
      'Pemeriksaan Manifest Penumpang': role['title'] != 'Finance & Gateway Auditor',
      'Lihat Riwayat Pemesanan Tiket': true,
      'Konfirmasi Bukti Pembayaran': role['title'].toString().contains('Super Admin') || role['title'].toString().contains('Finance'),
      'Approval Refund Tiket': role['title'].toString().contains('Super Admin') || role['title'].toString().contains('Finance'),
      'Export Laporan Transaksi': role['title'].toString().contains('Super Admin') || role['title'].toString().contains('Finance'),
      'Manajemen Armada & Depo Kereta': role['title'].toString().contains('Super Admin'),
      'Konfigurasi Tarif & Dynamic Pricing': role['title'].toString().contains('Super Admin') || role['title'].toString().contains('Finance'),
      'Kelola Akun Staf & Role RBAC': role['title'].toString().contains('Super Admin'),
      'Database Write & System Override': role['title'].toString().contains('Super Admin'),
    };

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setMatrixState) => Container(
          height: MediaQuery.of(ctx).size.height * 0.75,
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Matriks Izin Modul Akses',
                          style: AdminTheme.headingL,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Peran: ${role['title']}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AdminTheme.deepNavy,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AdminTheme.deepNavy.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      role['moduleCoverage'],
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: AdminTheme.deepNavy,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              Expanded(
                child: ListView(
                  children: [
                    _buildInteractiveMatrixGroup(
                      'OPERASIONAL & JADWAL',
                      [
                        'Lihat Jadwal Perjalanan KA',
                        'Ubah Status & Keterlambatan',
                        'Bypass Gate Turnstile Boarding',
                        'Pemeriksaan Manifest Penumpang',
                      ],
                      permissionStates,
                      setMatrixState,
                    ),
                    _buildInteractiveMatrixGroup(
                      'TRANSAKSI & KEUANGAN',
                      [
                        'Lihat Riwayat Pemesanan Tiket',
                        'Konfirmasi Bukti Pembayaran',
                        'Approval Refund Tiket',
                        'Export Laporan Transaksi',
                      ],
                      permissionStates,
                      setMatrixState,
                    ),
                    _buildInteractiveMatrixGroup(
                      'MASTER DATA & SISTEM',
                      [
                        'Manajemen Armada & Depo Kereta',
                        'Konfigurasi Tarif & Dynamic Pricing',
                        'Kelola Akun Staf & Role RBAC',
                        'Database Write & System Override',
                      ],
                      permissionStates,
                      setMatrixState,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),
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
                        showDialog(
                          context: context,
                          builder: (dCtx) => AlertDialog(
                            title: const Text('Konfirmasi Perubahan Izin',
                                style: AdminTheme.headingL),
                            content: Text(
                              'Mengubah wewenang izin untuk "${role['title']}" akan berdampak langsung ke seluruh akun staf yang ditugaskan. Lanjutkan?',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(dCtx),
                                child: const Text('Batal'),
                              ),
                              ElevatedButton(
                                onPressed: () {
                                  Navigator.pop(dCtx);
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Matriks izin wewenang ${role['title']} berhasil diperbarui.',
                                      ),
                                      backgroundColor: AdminTheme.deepNavy,
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                },
                                style: AdminTheme.primaryButton,
                                child: const Text('Ya, Simpan'),
                              ),
                            ],
                          ),
                        );
                      },
                      style: AdminTheme.primaryButton,
                      child: const Text('Simpan Izin'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInteractiveMatrixGroup(
    String groupTitle,
    List<String> permissions,
    Map<String, bool> states,
    StateSetter setMatrixState,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            groupTitle,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: AdminTheme.textMuted,
              letterSpacing: 0.6,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: AdminTheme.background,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AdminTheme.border),
          ),
          child: Column(
            children: permissions.map((p) {
              final isEnabled = states[p] ?? false;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        p,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: isEnabled ? FontWeight.w700 : FontWeight.w500,
                          color: isEnabled ? AdminTheme.textPrimary : AdminTheme.textMuted,
                        ),
                      ),
                    ),
                    Switch(
                      value: isEnabled,
                      activeColor: AdminTheme.deepNavy,
                      activeTrackColor: AdminTheme.deepNavy.withValues(alpha: 0.3),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      onChanged: (val) {
                        setMatrixState(() {
                          states[p] = val;
                        });
                      },
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchCtrl.text.toLowerCase();
    final filtered = _roles.where((r) {
      final matchesSearch = r['title'].toString().toLowerCase().contains(query) ||
          r['categoryBadge'].toString().toLowerCase().contains(query) ||
          r['description'].toString().toLowerCase().contains(query);
      if (!matchesSearch) return false;
      if (_selectedCategory.startsWith('Semua')) return true;
      return r['category'] == _selectedCategory;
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
                    color: AdminTheme.orange,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  'ROLE-BASED ACCESS CONTROL (RBAC)',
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
              'Policy v2.4',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: AdminTheme.deepNavy,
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
                    'Peran & Izin',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: AdminTheme.textPrimary,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Konfigurasi wewenang, modul izin & hak akses sistem TKA',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: AdminTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            ElevatedButton.icon(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Form pembuatan template peran baru dibuka'),
                    backgroundColor: AdminTheme.deepNavy,
                  ),
                );
              },
              icon: const Icon(Icons.add_moderator_rounded, size: 14),
              label: const Text(
                'Buat Peran',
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

        // KPI Counters Strip (Peran Sistem 6, Cakupan Izin 24 Modul)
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
                      'PERAN SISTEM',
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
                          '6',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: AdminTheme.textPrimary,
                          ),
                        ),
                        SizedBox(width: 6),
                        Text(
                          '4 Default • 2 Kustom',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            color: AdminTheme.textSecondary,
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
                      'CAKUPAN IZIN',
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
                          '24',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: AdminTheme.textPrimary,
                          ),
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Modul Akses Aktif',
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
          hintText: 'Cari peran, grup pengguna, atau modul...',
          padding: EdgeInsets.zero,
          onChanged: (_) => setState(() {}),
        ),

        const SizedBox(height: 10),

        // Filter Pills
        AdminFilterChips(
          options: _categoryFilters,
          selected: _selectedCategory,
          padding: EdgeInsets.zero,
          onSelected: (val) => setState(() => _selectedCategory = val),
        ),

        const SizedBox(height: 14),

        // Section header
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'DAFTAR PERAN OPERASIONAL',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: AdminTheme.textSecondary,
                letterSpacing: 0.5,
              ),
            ),
            Text(
              'Urut: Prioritas Sistem',
              style: TextStyle(fontSize: 9.5, color: AdminTheme.textMuted),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Role Cards List or Empty State
        if (filtered.isEmpty)
          AdminEmptyState(
            title: 'Peran Tidak Ditemukan',
            description:
                'Tidak ada peran atau modul wewenang yang cocok dengan kata kunci "${_searchCtrl.text}" atau kategori yang dipilih.',
            onReset: () {
              setState(() {
                _searchCtrl.clear();
                _selectedCategory = 'Semua Peran (6)';
              });
            },
          )
        else
          ...filtered.map((r) => _buildRoleCard(r)),
      ],
    );
  }

  Widget _buildRoleCard(Map<String, dynamic> r) {
    final bool isLocked = r['isLocked'] == true;
    final List<String> chips = List<String>.from(r['chips']);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: AdminTheme.elevatedCardDecoration,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Category badge + Title + Lock
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: isLocked
                          ? AdminTheme.deepNavy
                          : AdminTheme.deepNavy.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      r['categoryBadge'],
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w900,
                        color: isLocked ? Colors.white : AdminTheme.deepNavy,
                      ),
                    ),
                  ),
                  if (isLocked) ...[
                    const SizedBox(width: 6),
                    const Icon(Icons.lock_rounded, size: 12, color: AdminTheme.textMuted),
                  ],
                ],
              ),
              IconButton(
                icon: const Icon(Icons.more_vert_rounded, size: 16),
                color: AdminTheme.textMuted,
                visualDensity: VisualDensity.compact,
                onPressed: () {},
              ),
            ],
          ),

          const SizedBox(height: 4),

          Text(
            r['title'],
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: AdminTheme.textPrimary,
            ),
          ),

          const SizedBox(height: 4),

          Text(
            r['description'],
            style: const TextStyle(
              fontSize: 10.5,
              color: AdminTheme.textSecondary,
              height: 1.35,
            ),
          ),

          const SizedBox(height: 10),

          // Coverage Row: Staff Assigned & Module Coverage
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AdminTheme.background,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.people_outline_rounded,
                        size: 13, color: AdminTheme.deepNavy),
                    const SizedBox(width: 5),
                    Text(
                      r['assignedStaff'],
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AdminTheme.textPrimary,
                      ),
                    ),
                  ],
                ),
                Text(
                  r['moduleCoverage'],
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF10B981),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Permission Chips
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: chips.map((c) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AdminTheme.border),
                ),
                child: Text(
                  c,
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: AdminTheme.textSecondary,
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 12),

          // Action Buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _showPermissionMatrixModal(r),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    side: const BorderSide(color: AdminTheme.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Lihat Matriks Detail',
                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Kelola anggota peran ${r['title']} terbuka'),
                        backgroundColor: AdminTheme.deepNavy,
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AdminTheme.deepNavy,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Kelola Anggota',
                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800),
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
