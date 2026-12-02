import 'package:flutter/material.dart';
import '../theme/admin_theme.dart';
import '../widgets/admin_search_bar.dart';
import '../widgets/admin_filter_chips.dart';
import '../widgets/admin_status_badge.dart';
import '../widgets/admin_empty_state.dart';

/// Screen 2: Data Kereta Api (Fleet Master Control)
class DataKeretaScreen extends StatefulWidget {
  const DataKeretaScreen({super.key});

  @override
  State<DataKeretaScreen> createState() => _DataKeretaScreenState();
}

class _DataKeretaScreenState extends State<DataKeretaScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedFilter = 'Semua (38)';

  final List<String> _filters = [
    'Semua (38)',
    'Eksekutif (14)',
    'Campuran (16)',
    'Ekonomi (8)',
  ];

  final List<Map<String, dynamic>> _trains = [
    {
      'code': 'KA 1 / KA 2',
      'route': 'Gambir — Surabaya Pasarturi',
      'name': 'Argo Bromo Anggrek',
      'type': 'Eksekutif SS (New Gen)',
      'capacity': '400 Kursi (8E + 1M + 1P)',
      'depo': 'JNG (Jakarta Gudang)',
      'speed': '120 km/jam (High Speed)',
      'status': 'Aktif Operasional',
      'kemenhub': 'Valid',
      'category': 'Eksekutif',
    },
    {
      'code': 'KA 67 / KA 68',
      'route': 'Gambir — Yogyakarta',
      'name': 'Taksaka',
      'type': 'Eksekutif Hype Trip',
      'capacity': '350 Kursi Penumpang',
      'depo': 'YK (Yogyakarta)',
      'speed': 'Siap Dinas 100%',
      'status': 'Aktif Operasional',
      'kemenhub': 'Valid',
      'category': 'Eksekutif',
    },
    {
      'code': 'KA 55 / KA 56',
      'route': 'Gambir — Malang',
      'name': 'Gajayana',
      'type': 'Eksekutif & Luxury',
      'capacity': '320 Kursi (Inc. Luxury)',
      'depo': 'ML (Malang Kotabaru)',
      'speed': 'Dalam Perjalanan',
      'status': 'Aktif Operasional',
      'kemenhub': 'Valid',
      'category': 'Campuran',
    },
    {
      'code': 'KA 205A / 206A',
      'route': 'Surabaya Gubeng — Ketapang',
      'name': 'Mutiara Timur',
      'type': 'Eksekutif & Bisnis',
      'capacity': '420 Kursi Campuran',
      'depo': 'BW (Banyuwangi)',
      'speed': 'Estimasi Siap 22 Okt',
      'status': 'Perawatan Depo',
      'kemenhub': 'Periodic Inspection P48',
      'category': 'Campuran',
    },
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showAddEditTrainModal({Map<String, dynamic>? train}) {
    final isEdit = train != null;
    final codeCtrl = TextEditingController(text: train?['code'] ?? '');
    final nameCtrl = TextEditingController(text: train?['name'] ?? '');
    final routeCtrl = TextEditingController(text: train?['route'] ?? '');
    final typeCtrl = TextEditingController(text: train?['type'] ?? '');
    final capCtrl = TextEditingController(text: train?['capacity'] ?? '');
    final depoCtrl = TextEditingController(text: train?['depo'] ?? '');
    String status = train?['status'] ?? 'Aktif Operasional';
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isEdit ? 'Edit Data Rangkaian KA' : 'Tambah Armada Kereta',
                      style: AdminTheme.headingL,
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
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
                _buildField('Kode Armada KA *', codeCtrl, 'Misal: KA 1 / KA 2'),
                const SizedBox(height: 10),
                _buildField('Nama Kereta Api *', nameCtrl, 'Misal: Argo Bromo Anggrek'),
                const SizedBox(height: 10),
                _buildField('Rute Relasi', routeCtrl, 'Misal: Gambir — Surabaya Pasarturi'),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _buildField('Tipe Rangkaian', typeCtrl, 'Eksekutif SS')),
                    const SizedBox(width: 10),
                    Expanded(child: _buildField('Kapasitas Kursi', capCtrl, '400 Kursi')),
                  ],
                ),
                const SizedBox(height: 10),
                _buildField('Depo Induk Perawatan', depoCtrl, 'JNG (Jakarta Gudang)'),
                const SizedBox(height: 14),
                const Text(
                  'Status Operasional',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: ['Aktif Operasional', 'Perawatan Depo', 'Cadangan Siaga']
                      .map((st) {
                    final sel = status == st;
                    return ChoiceChip(
                      label: Text(st),
                      selected: sel,
                      onSelected: (_) => setModalState(() => status = st),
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
                          final code = codeCtrl.text.trim();
                          final name = nameCtrl.text.trim();

                          if (code.isEmpty) {
                            setModalState(() {
                              errorMsg = 'Kode Armada KA wajib diisi!';
                            });
                            return;
                          }
                          if (name.isEmpty) {
                            setModalState(() {
                              errorMsg = 'Nama Kereta Api wajib diisi!';
                            });
                            return;
                          }

                          // Duplicate check when adding
                          if (!isEdit &&
                              _trains.any((t) =>
                                  t['code'].toString().toUpperCase() ==
                                  code.toUpperCase())) {
                            setModalState(() {
                              errorMsg = 'Kode KA "$code" sudah terdaftar!';
                            });
                            return;
                          }

                          Navigator.pop(ctx);
                          setState(() {
                            if (isEdit) {
                              final idx = _trains.indexOf(train);
                              if (idx != -1) {
                                _trains[idx] = {
                                  ...train,
                                  'code': code,
                                  'name': name,
                                  'route': routeCtrl.text.trim().isNotEmpty
                                      ? routeCtrl.text.trim()
                                      : train['route'],
                                  'type': typeCtrl.text.trim().isNotEmpty
                                      ? typeCtrl.text.trim()
                                      : train['type'],
                                  'capacity': capCtrl.text.trim().isNotEmpty
                                      ? capCtrl.text.trim()
                                      : train['capacity'],
                                  'depo': depoCtrl.text.trim().isNotEmpty
                                      ? depoCtrl.text.trim()
                                      : train['depo'],
                                  'status': status,
                                };
                              }
                            } else {
                              _trains.insert(0, {
                                'code': code,
                                'name': name,
                                'route': routeCtrl.text.trim().isNotEmpty
                                    ? routeCtrl.text.trim()
                                    : 'Gambir — Yogyakarta',
                                'type': typeCtrl.text.trim().isNotEmpty
                                    ? typeCtrl.text.trim()
                                    : 'Eksekutif SS (New Gen)',
                                'capacity': capCtrl.text.trim().isNotEmpty
                                    ? capCtrl.text.trim()
                                    : '400 Kursi (8E + 1M + 1P)',
                                'depo': depoCtrl.text.trim().isNotEmpty
                                    ? depoCtrl.text.trim()
                                    : 'JNG (Jakarta Gudang)',
                                'speed': '120 km/jam (High Speed)',
                                'status': status,
                                'kemenhub': 'Valid',
                                'category': 'Eksekutif',
                              });
                            }
                          });

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isEdit
                                    ? 'Data $name berhasil diperbarui'
                                    : 'Armada kereta $name berhasil ditambahkan',
                              ),
                              backgroundColor: AdminTheme.deepNavy,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        style: AdminTheme.primaryButton,
                        child: Text(isEdit ? 'Simpan Perubahan' : 'Tambah Armada'),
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
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: AdminTheme.textPrimary,
          ),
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
    final filtered = _trains.where((t) {
      final matchesSearch = t['name'].toString().toLowerCase().contains(query) ||
          t['code'].toString().toLowerCase().contains(query) ||
          t['route'].toString().toLowerCase().contains(query);
      if (!matchesSearch) return false;
      if (_selectedFilter.startsWith('Semua')) return true;
      if (_selectedFilter.startsWith('Eksekutif')) {
        return t['category'] == 'Eksekutif';
      }
      if (_selectedFilter.startsWith('Campuran')) {
        return t['category'] == 'Campuran';
      }
      return true;
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
      children: [
        // Top Header Info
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
                  'FLEET MASTER CONTROL',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    color: AdminTheme.textSecondary,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0x1F10B981),
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text(
                'Updated Live',
                style: TextStyle(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF10B981),
                ),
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
                    'Manajemen Data Kereta',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: AdminTheme.textPrimary,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Total 38 Rangkaian Armada Aktif Terdaftar',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: AdminTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            ElevatedButton.icon(
              onPressed: () => _showAddEditTrainModal(),
              icon: const Icon(Icons.add_rounded, size: 15),
              label: const Text(
                'Tambah Kereta',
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

        // Search Bar
        AdminSearchBar(
          controller: _searchCtrl,
          hintText: 'Cari kode KA atau nama armada...',
          padding: EdgeInsets.zero,
          onChanged: (_) => setState(() {}),
        ),

        const SizedBox(height: 10),

        // Filter chips
        AdminFilterChips(
          options: _filters,
          selected: _selectedFilter,
          padding: EdgeInsets.zero,
          onSelected: (val) => setState(() => _selectedFilter = val),
        ),

        const SizedBox(height: 14),

        // Train Cards or Empty State
        if (filtered.isEmpty)
          AdminEmptyState(
            title: 'Armada Tidak Ditemukan',
            description:
                'Tidak ada data kereta api yang sesuai dengan kata kunci "${_searchCtrl.text}" atau filter yang dipilih.',
            onReset: () {
              setState(() {
                _searchCtrl.clear();
                _selectedFilter = 'Semua (38)';
              });
            },
          )
        else
          ...filtered.map((train) => _buildTrainCard(train)),

        const SizedBox(height: 16),

        // Bottom Summary Card (Ringkasan Status Armada)
        _buildFleetSummaryCard(),
      ],
    );
  }

  Widget _buildTrainCard(Map<String, dynamic> train) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: AdminTheme.elevatedCardDecoration,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Code & Route + Status Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AdminTheme.deepNavy,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          train['code'],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        train['route'],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AdminTheme.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              AdminStatusBadge(status: train['status']),
            ],
          ),

          const SizedBox(height: 6),

          // Train Name
          Text(
            train['name'],
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w900,
              color: AdminTheme.textPrimary,
            ),
          ),

          const SizedBox(height: 10),

          // 2x2 Specs Grid
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AdminTheme.background,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildSpecItem('TIPE RANGKAIAN', train['type']),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildSpecItem('KAPASITAS & FORMASI', train['capacity']),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _buildSpecItem('DEPO INDUK', train['depo']),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildSpecItem('STATUS TEKNIS', train['speed']),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // Footer: Kemenhub + Actions
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.verified_outlined,
                      size: 13,
                      color: Color(0xFF10B981),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        'Kemenhub: ${train['kemenhub']}',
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
              ),
              const SizedBox(width: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _showAddEditTrainModal(train: train),
                    icon: const Icon(Icons.edit_outlined, size: 12),
                    label: const Text(
                      'Edit Data',
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      side: const BorderSide(color: AdminTheme.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.more_vert_rounded, size: 16),
                    color: AdminTheme.textSecondary,
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () {},
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSpecItem(String title, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
            color: AdminTheme.textMuted,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: AdminTheme.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildFleetSummaryCard() {
    return Container(
      decoration: AdminTheme.elevatedCardDecoration,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Ringkasan Status Armada',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AdminTheme.textPrimary,
                ),
              ),
              Text(
                'Hari Ini',
                style: TextStyle(
                  fontSize: 10,
                  color: AdminTheme.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildMetricCol('34', 'Siap Operasi', const Color(0xFF10B981)),
              ),
              Container(width: 1, height: 30, color: AdminTheme.border),
              Expanded(
                child: _buildMetricCol('3', 'Dalam Rawat', const Color(0xFFF59E0B)),
              ),
              Container(width: 1, height: 30, color: AdminTheme.border),
              Expanded(
                child: _buildMetricCol('1', 'Cadangan Siaga', const Color(0xFF38BDF8)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Tingkat Kesiapan Armada (Readiness)',
                style: TextStyle(fontSize: 9.5, color: AdminTheme.textSecondary),
              ),
              const Text(
                '89.4%',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF10B981),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: const LinearProgressIndicator(
              value: 0.894,
              minHeight: 5,
              backgroundColor: AdminTheme.border,
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF10B981)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCol(String value, String label, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
            color: AdminTheme.textSecondary,
          ),
        ),
      ],
    );
  }
}
