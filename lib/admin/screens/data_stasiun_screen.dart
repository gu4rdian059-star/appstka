import 'package:flutter/material.dart';
import '../theme/admin_theme.dart';
import '../widgets/admin_search_bar.dart';
import '../widgets/admin_filter_chips.dart';
import '../widgets/admin_status_badge.dart';
import '../widgets/admin_empty_state.dart';

/// Screen 3: Data Stasiun (Database Operasional Aktif)
class DataStasiunScreen extends StatefulWidget {
  const DataStasiunScreen({super.key});

  @override
  State<DataStasiunScreen> createState() => _DataStasiunScreenState();
}

class _DataStasiunScreenState extends State<DataStasiunScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedDaop = 'Semua DAOP';

  final List<String> _daopFilters = [
    'Semua DAOP',
    'DAOP 1 JKT',
    'DAOP 2 BD',
    'DAOP 6 YK',
    'DAOP 8 SBY',
  ];

  final List<Map<String, dynamic>> _stations = [
    {
      'name': 'Gambir (GMR)',
      'code': 'GMR',
      'type': 'Stasiun Besar Tipe A',
      'status': 'Aktif Melayani',
      'region': 'Jakarta Pusat • DAOP 1 Jakarta',
      'elevation': '+16 mdpl',
      'tracks': '4 Jalur Aktif',
      'facilities': ['Face Recognition Gate', 'Executive Lounge', 'Coworking'],
      'daop': 'DAOP 1 JKT',
    },
    {
      'name': 'Pasar Senen (PSE)',
      'code': 'PSE',
      'type': 'Stasiun Besar Tipe A',
      'status': 'Aktif Melayani',
      'region': 'Jakarta Pusat • DAOP 1 Jakarta',
      'elevation': '+4.70 mdpl',
      'tracks': '6 Jalur Aktif',
      'facilities': ['Turnstile Boarding', 'Musholla B2', 'CS Layanan Pax'],
      'daop': 'DAOP 1 JKT',
    },
    {
      'name': 'Yogyakarta (YK)',
      'code': 'YK',
      'type': 'Stasiun Besar Tipe A',
      'status': 'Aktif Melayani',
      'region': 'Kota Yogyakarta • DAOP 6',
      'elevation': '+113 mdpl',
      'tracks': '6 Jalur Aktif',
      'facilities': ['Heritage Cagar Budaya', 'Turnstile Auto Gate', 'Shower & Locker'],
      'daop': 'DAOP 6 YK',
    },
    {
      'name': 'Surabaya Pasarturi (SBI)',
      'code': 'SBI',
      'type': 'Stasiun Besar Tipe A',
      'status': 'Aktif Melayani',
      'region': 'Surabaya • DAOP 8',
      'elevation': '+1.0 mdpl',
      'tracks': '6 Jalur Aktif',
      'facilities': ['Face Recognition Gate', 'Co-working Space', 'Peron Luas'],
      'daop': 'DAOP 8 SBY',
    },
    {
      'name': 'Cipeundeuy (CPD)',
      'code': 'CPD',
      'type': 'Stasiun Khusus Teknis',
      'status': 'Wajib Berhenti',
      'region': 'Kab. Garut • DAOP 2 Bandung',
      'elevation': '+772 mdpl',
      'tracks': '3 Jalur Aktif',
      'facilities': ['Pemeriksaan Rem Teknis', 'Uji Traksi Dinamis'],
      'daop': 'DAOP 2 BD',
    },
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showAddEditStationModal({Map<String, dynamic>? station}) {
    final isEdit = station != null;
    final nameCtrl = TextEditingController(text: station?['name'] ?? '');
    final codeCtrl = TextEditingController(text: station?['code'] ?? '');
    final regionCtrl = TextEditingController(text: station?['region'] ?? '');
    final elevCtrl = TextEditingController(text: station?['elevation'] ?? '');
    final tracksCtrl = TextEditingController(text: station?['tracks'] ?? '');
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
                  isEdit ? 'Edit Data Stasiun' : 'Tambah Stasiun Baru',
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
                _buildField('Nama Stasiun & Kode Singkat *', nameCtrl, 'Misal: Gambir (GMR)'),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _buildField('Kode Stasiun *', codeCtrl, 'GMR')),
                    const SizedBox(width: 10),
                    Expanded(child: _buildField('Elevasi (mdpl)', elevCtrl, '+16 mdpl')),
                  ],
                ),
                const SizedBox(height: 10),
                _buildField('Wilayah & DAOP', regionCtrl, 'Jakarta Pusat • DAOP 1'),
                const SizedBox(height: 10),
                _buildField('Jumlah Jalur Aktif', tracksCtrl, '4 Jalur Aktif'),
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
                          final code = codeCtrl.text.trim().toUpperCase();

                          if (name.isEmpty) {
                            setModalState(() => errorMsg = 'Nama Stasiun wajib diisi!');
                            return;
                          }
                          if (code.isEmpty) {
                            setModalState(() => errorMsg = 'Kode Stasiun wajib diisi!');
                            return;
                          }

                          if (!isEdit &&
                              _stations.any((s) =>
                                  s['code'].toString().toUpperCase() == code)) {
                            setModalState(() =>
                                errorMsg = 'Kode Stasiun "$code" sudah terdaftar!');
                            return;
                          }

                          Navigator.pop(ctx);
                          setState(() {
                            if (isEdit) {
                              final idx = _stations.indexOf(station);
                              if (idx != -1) {
                                _stations[idx] = {
                                  ...station,
                                  'name': name,
                                  'code': code,
                                  'region': regionCtrl.text.trim().isNotEmpty
                                      ? regionCtrl.text.trim()
                                      : station['region'],
                                  'elevation': elevCtrl.text.trim().isNotEmpty
                                      ? elevCtrl.text.trim()
                                      : station['elevation'],
                                  'tracks': tracksCtrl.text.trim().isNotEmpty
                                      ? tracksCtrl.text.trim()
                                      : station['tracks'],
                                };
                              }
                            } else {
                              _stations.insert(0, {
                                'name': name,
                                'code': code,
                                'type': 'Stasiun Besar Tipe A',
                                'status': 'Aktif Melayani',
                                'region': regionCtrl.text.trim().isNotEmpty
                                    ? regionCtrl.text.trim()
                                    : 'Wilayah Operasi Terpadu',
                                'elevation': elevCtrl.text.trim().isNotEmpty
                                    ? elevCtrl.text.trim()
                                    : '+25 mdpl',
                                'tracks': tracksCtrl.text.trim().isNotEmpty
                                    ? tracksCtrl.text.trim()
                                    : '4 Jalur Aktif',
                                'facilities': ['Turnstile Boarding', 'CS Layanan Pax', 'Ruang Tunggu'],
                                'daop': 'DAOP 1 JKT',
                              });
                            }
                          });

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isEdit
                                    ? 'Stasiun $name berhasil diperbarui'
                                    : 'Stasiun baru $name berhasil ditambahkan ke database',
                              ),
                              backgroundColor: AdminTheme.deepNavy,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        style: AdminTheme.primaryButton,
                        child: Text(isEdit ? 'Simpan' : 'Tambah Stasiun'),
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
    final filtered = _stations.where((s) {
      final matchesSearch = s['name'].toString().toLowerCase().contains(query) ||
          s['code'].toString().toLowerCase().contains(query) ||
          s['region'].toString().toLowerCase().contains(query);
      if (!matchesSearch) return false;
      if (_selectedDaop == 'Semua DAOP') return true;
      return s['daop'] == _selectedDaop;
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
                  'DATABASE OPERASIONAL AKTIF',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    color: AdminTheme.textSecondary,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
            const Text(
              'Total: 148 Stasiun',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AdminTheme.textMuted,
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
                    'Manajemen Data Stasiun',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: AdminTheme.textPrimary,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Kelola Stasiun, Fasilitas & Simpul Daop',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: AdminTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            ElevatedButton.icon(
              onPressed: () => _showAddEditStationModal(),
              icon: const Icon(Icons.add_rounded, size: 15),
              label: const Text(
                'Tambah Stasiun',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AdminTheme.deepNavy,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // KPI Counters Strip
        _buildKpiCountersStrip(),

        const SizedBox(height: 12),

        // Search Bar
        AdminSearchBar(
          controller: _searchCtrl,
          hintText: 'Cari nama stasiun, kota, kode (GMR, SGU, YK)...',
          padding: EdgeInsets.zero,
          onChanged: (_) => setState(() {}),
        ),

        const SizedBox(height: 10),

        // DAOP Filters
        AdminFilterChips(
          options: _daopFilters,
          selected: _selectedDaop,
          padding: EdgeInsets.zero,
          onSelected: (val) => setState(() => _selectedDaop = val),
        ),

        const SizedBox(height: 14),

        // Station Cards List or Empty State
        if (filtered.isEmpty)
          AdminEmptyState(
            title: 'Stasiun Tidak Ditemukan',
            description:
                'Tidak ada data stasiun yang sesuai dengan kata kunci "${_searchCtrl.text}" atau filter DAOP yang dipilih.',
            onReset: () {
              setState(() {
                _searchCtrl.clear();
                _selectedDaop = 'Semua DAOP';
              });
            },
          )
        else
          ...filtered.map((station) => _buildStationCard(station)),
      ],
    );
  }

  Widget _buildKpiCountersStrip() {
    return Container(
      decoration: AdminTheme.elevatedCardDecoration,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Expanded(child: _buildMiniStat('AKTIF', '138', const Color(0xFF10B981))),
          Container(width: 1, height: 24, color: AdminTheme.border),
          Expanded(child: _buildMiniStat('PERBAIKAN', '4', const Color(0xFFF59E0B))),
          Container(width: 1, height: 24, color: AdminTheme.border),
          Expanded(child: _buildMiniStat('NON-AKTIF', '6', const Color(0xFFEF4444))),
          Container(width: 1, height: 24, color: AdminTheme.border),
          Expanded(child: _buildMiniStat('PASSENGER', '28', AdminTheme.deepNavy)),
        ],
      ),
    );
  }

  Widget _buildMiniStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 8,
            fontWeight: FontWeight.w700,
            color: AdminTheme.textMuted,
            letterSpacing: 0.4,
          ),
        ),
      ],
    );
  }

  Widget _buildStationCard(Map<String, dynamic> s) {
    final List<String> facilities = List<String>.from(s['facilities']);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: AdminTheme.elevatedCardDecoration,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          s['name'],
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: AdminTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: AdminTheme.background,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: AdminTheme.border),
                          ),
                          child: Text(
                            s['type'],
                            style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                              color: AdminTheme.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      s['region'],
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AdminTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              AdminStatusBadge(status: s['status']),
            ],
          ),

          const SizedBox(height: 10),

          // Technical metrics (Elevation & Tracks)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AdminTheme.background,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Icon(Icons.terrain_outlined, size: 13, color: AdminTheme.deepNavy),
                      const SizedBox(width: 5),
                      Text(
                        'Elevasi: ${s['elevation']}',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: AdminTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Row(
                    children: [
                      const Icon(Icons.alt_route_rounded, size: 13, color: AdminTheme.orange),
                      const SizedBox(width: 5),
                      Text(
                        s['tracks'],
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: AdminTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Facilities chips
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: facilities.map((f) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AdminTheme.border),
                ),
                child: Text(
                  f,
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: AdminTheme.textSecondary,
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 10),

          // Action Buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Fasilitas ${s['name']} termutakhir'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                icon: const Icon(Icons.info_outline_rounded, size: 12),
                label: const Text(
                  'Detail Fasilitas',
                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  side: const BorderSide(color: AdminTheme.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: () => _showAddEditStationModal(station: s),
                icon: const Icon(Icons.edit_outlined, size: 12),
                label: const Text(
                  'Edit',
                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminTheme.deepNavy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  visualDensity: VisualDensity.compact,
                  elevation: 0,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
