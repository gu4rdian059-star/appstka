import 'package:flutter/material.dart';
import '../theme/admin_theme.dart';
import '../widgets/admin_search_bar.dart';
import '../widgets/admin_filter_chips.dart';
import '../widgets/admin_empty_state.dart';

/// Screen 4: Data Rute & Koridor (Sistem Kontrol Grafik Perjalanan)
class DataRuteScreen extends StatefulWidget {
  const DataRuteScreen({super.key});

  @override
  State<DataRuteScreen> createState() => _DataRuteScreenState();
}

class _DataRuteScreenState extends State<DataRuteScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedCorridor = 'Semua Jalur (64)';

  final List<String> _corridorFilters = [
    'Semua Jalur (64)',
    'Lintas Utara',
    'Lintas Selatan',
    'Lintas Tengah',
    'Jalur Timur',
  ];

  final List<Map<String, dynamic>> _routes = [
    {
      'code': 'RT-01',
      'corridor': 'LINTAS PANTURA',
      'trackType': 'Double Track',
      'origin': 'Gambir',
      'originCode': 'GMR',
      'dest': 'Surabaya Pasarturi',
      'destCode': 'SBI',
      'distance': '725 km',
      'duration': '8j 15m',
      'stops': ['CN (Cirebon)', 'SMT (Semarang)', 'SBI'],
      'tripsPerDay': 6,
      'trains': 'Argo Bromo Anggrek, Sembrani',
      'corridorCategory': 'Lintas Utara',
    },
    {
      'code': 'RT-04',
      'corridor': 'LINTAS TENGAH',
      'trackType': 'DT Lengkap',
      'origin': 'Gambir',
      'originCode': 'GMR',
      'dest': 'Yogyakarta',
      'destCode': 'YK',
      'distance': '512 km',
      'duration': '6j 15m',
      'stops': ['CN', 'Bumiayu', 'PWT', 'KYA', 'KTA'],
      'tripsPerDay': 8,
      'trains': 'Taksaka, Argo Dwipangga',
      'corridorCategory': 'Lintas Tengah',
    },
    {
      'code': 'RT-12',
      'corridor': 'JALUR TIMUR',
      'trackType': 'Single Track',
      'origin': 'Surabaya Gubeng',
      'originCode': 'SGU',
      'dest': 'Ketapang',
      'destCode': 'KTG',
      'distance': '298 km',
      'duration': '6j 15m',
      'stops': ['Sidoarjo', 'Bangil', 'Probolinggo', 'JBR'],
      'tripsPerDay': 4,
      'trains': 'Sri Tanjung, Blambangan',
      'corridorCategory': 'Jalur Timur',
    },
    {
      'code': 'RT-02',
      'corridor': 'LINTAS SELATAN',
      'trackType': 'Double Track',
      'origin': 'Gambir',
      'originCode': 'GMR',
      'dest': 'Bandung',
      'destCode': 'BD',
      'distance': '169 km',
      'duration': '2j 45m',
      'stops': ['Cimahi', 'Sasaksaat', 'Purwakarta'],
      'tripsPerDay': 12,
      'trains': 'Argo Parahyangan',
      'corridorCategory': 'Lintas Selatan',
    },
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showAddEditRouteModal({Map<String, dynamic>? route}) {
    final isEdit = route != null;
    final codeCtrl = TextEditingController(text: route?['code'] ?? '');
    final corridorCtrl = TextEditingController(text: route?['corridor'] ?? '');
    final originCtrl = TextEditingController(text: route?['origin'] ?? '');
    final destCtrl = TextEditingController(text: route?['dest'] ?? '');
    final distCtrl = TextEditingController(text: route?['distance'] ?? '');
    final durCtrl = TextEditingController(text: route?['duration'] ?? '');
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
                  isEdit ? 'Edit Koridor Rute' : 'Buat Rute & Koridor Baru',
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
                Row(
                  children: [
                    Expanded(child: _buildField('Kode Rute *', codeCtrl, 'Misal: RT-05')),
                    const SizedBox(width: 10),
                    Expanded(child: _buildField('Lintasan / Koridor', corridorCtrl, 'Lintas Utara')),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _buildField('Stasiun Asal *', originCtrl, 'Gambir (GMR)')),
                    const SizedBox(width: 10),
                    Expanded(child: _buildField('Stasiun Tujuan *', destCtrl, 'Surabaya (SBI)')),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _buildField('Jarak (km)', distCtrl, '725 km')),
                    const SizedBox(width: 10),
                    Expanded(child: _buildField('Waktu Tempuh', durCtrl, '8j 15m')),
                  ],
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
                          final code = codeCtrl.text.trim().toUpperCase();
                          final origin = originCtrl.text.trim();
                          final dest = destCtrl.text.trim();

                          if (code.isEmpty) {
                            setModalState(() => errorMsg = 'Kode rute wajib diisi!');
                            return;
                          }
                          if (origin.isEmpty || dest.isEmpty) {
                            setModalState(() => errorMsg = 'Stasiun asal dan tujuan wajib diisi!');
                            return;
                          }

                          if (!isEdit &&
                              _routes.any((r) => r['code'].toString().toUpperCase() == code)) {
                            setModalState(() => errorMsg = 'Kode rute "$code" sudah terdaftar!');
                            return;
                          }

                          Navigator.pop(ctx);
                          setState(() {
                            if (isEdit) {
                              final idx = _routes.indexOf(route);
                              if (idx != -1) {
                                _routes[idx] = {
                                  ...route,
                                  'code': code,
                                  'corridor': corridorCtrl.text.trim().isNotEmpty
                                      ? corridorCtrl.text.trim()
                                      : route['corridor'],
                                  'origin': origin,
                                  'dest': dest,
                                  'distance': distCtrl.text.trim().isNotEmpty
                                      ? distCtrl.text.trim()
                                      : route['distance'],
                                  'duration': durCtrl.text.trim().isNotEmpty
                                      ? durCtrl.text.trim()
                                      : route['duration'],
                                };
                              }
                            } else {
                              _routes.insert(0, {
                                'code': code,
                                'corridor': corridorCtrl.text.trim().isNotEmpty
                                    ? corridorCtrl.text.trim()
                                    : 'LINTAS OPERASIONAL',
                                'trackType': 'Double Track',
                                'origin': origin,
                                'originCode': origin.length >= 3 ? origin.substring(0, 3).toUpperCase() : 'STA',
                                'dest': dest,
                                'destCode': dest.length >= 3 ? dest.substring(0, 3).toUpperCase() : 'END',
                                'distance': distCtrl.text.trim().isNotEmpty ? distCtrl.text.trim() : '350 km',
                                'duration': durCtrl.text.trim().isNotEmpty ? durCtrl.text.trim() : '4j 30m',
                                'stops': ['Stasiun Antara 1', 'Stasiun Antara 2'],
                                'tripsPerDay': 6,
                                'trains': 'KA Reguler & Tambahan',
                                'corridorCategory': 'Lintas Utara',
                              });
                            }
                          });

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isEdit
                                    ? 'Rute $code berhasil diperbarui'
                                    : 'Rute baru $code berhasil disimpan ke grafik dinas',
                              ),
                              backgroundColor: AdminTheme.deepNavy,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        style: AdminTheme.primaryButton,
                        child: Text(isEdit ? 'Simpan' : 'Buat Rute'),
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
    final filtered = _routes.where((r) {
      final matchesSearch = r['code'].toString().toLowerCase().contains(query) ||
          r['corridor'].toString().toLowerCase().contains(query) ||
          r['origin'].toString().toLowerCase().contains(query) ||
          r['dest'].toString().toLowerCase().contains(query);
      if (!matchesSearch) return false;
      if (_selectedCorridor.startsWith('Semua')) return true;
      return r['corridorCategory'] == _selectedCorridor;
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
                  'SISTEM KONTROL GRAFIK PERJALANAN',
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
              'Master Rute',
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
                    'Manajemen Data Rute',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: AdminTheme.textPrimary,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    '64 Koridor Rute KA Antarkota & Aglomerasi',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: AdminTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            ElevatedButton.icon(
              onPressed: () => _showAddEditRouteModal(),
              icon: const Icon(Icons.add_rounded, size: 15),
              label: const Text(
                'Buat Rute',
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

        // KPI Counters (Rel Aktif 5.342 km, Peta Jalur Skematik Siap)
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: AdminTheme.elevatedCardDecoration,
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AdminTheme.deepNavy.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.straighten_rounded,
                          size: 18, color: AdminTheme.deepNavy),
                    ),
                    const SizedBox(width: 10),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'REL AKTIF',
                          style: TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                            color: AdminTheme.textMuted,
                            letterSpacing: 0.5,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          '5.342 km',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: AdminTheme.textPrimary,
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
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AdminTheme.orange.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.map_outlined,
                          size: 18, color: AdminTheme.orange),
                    ),
                    const SizedBox(width: 10),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PETA JALUR',
                          style: TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                            color: AdminTheme.textMuted,
                            letterSpacing: 0.5,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Skematik Siap',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: AdminTheme.textPrimary,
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
          hintText: 'Cari rute atau lintasan...',
          padding: EdgeInsets.zero,
          onChanged: (_) => setState(() {}),
        ),

        const SizedBox(height: 10),

        // Corridor Filters
        AdminFilterChips(
          options: _corridorFilters,
          selected: _selectedCorridor,
          padding: EdgeInsets.zero,
          onSelected: (val) => setState(() => _selectedCorridor = val),
        ),

        const SizedBox(height: 14),

        // Route Cards List or Empty State
        if (filtered.isEmpty)
          AdminEmptyState(
            title: 'Rute Tidak Ditemukan',
            description:
                'Tidak ada data rute atau koridor yang sesuai dengan kata kunci "${_searchCtrl.text}" atau filter yang dipilih.',
            onReset: () {
              setState(() {
                _searchCtrl.clear();
                _selectedCorridor = 'Semua Jalur (64)';
              });
            },
          )
        else
          ...filtered.map((route) => _buildRouteCard(route)),
      ],
    );
  }

  Widget _buildRouteCard(Map<String, dynamic> r) {
    final List<String> stops = List<String>.from(r['stops']);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: AdminTheme.elevatedCardDecoration,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: Code, Corridor, Track Type
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AdminTheme.deepNavy,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      r['code'],
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    r['corridor'],
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AdminTheme.deepNavy,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AdminTheme.background,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AdminTheme.border),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.alt_route, size: 11, color: AdminTheme.textSecondary),
                    const SizedBox(width: 4),
                    Text(
                      r['trackType'],
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: AdminTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Visual Route Timeline
          Row(
            children: [
              // Origin
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r['origin'],
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AdminTheme.textPrimary,
                    ),
                  ),
                  Text(
                    r['originCode'],
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: AdminTheme.textMuted,
                    ),
                  ),
                ],
              ),

              // Route Line with metrics
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Column(
                    children: [
                      Text(
                        '${r['distance']} • ${r['duration']}',
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: AdminTheme.orange,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: AdminTheme.deepNavy,
                              shape: BoxShape.circle,
                            ),
                          ),
                          Expanded(
                            child: Container(
                              height: 2,
                              color: AdminTheme.border,
                            ),
                          ),
                          Container(
                            width: 5,
                            height: 5,
                            decoration: const BoxDecoration(
                              color: AdminTheme.orange,
                              shape: BoxShape.circle,
                            ),
                          ),
                          Expanded(
                            child: Container(
                              height: 2,
                              color: AdminTheme.border,
                            ),
                          ),
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: AdminTheme.deepNavy,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Destination
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    r['dest'],
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AdminTheme.textPrimary,
                    ),
                  ),
                  Text(
                    r['destCode'],
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: AdminTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Singgah (Stops)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AdminTheme.background,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Text(
                  'SINGGAH: ',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: AdminTheme.textMuted,
                  ),
                ),
                Expanded(
                  child: Text(
                    stops.join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AdminTheme.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // Footer: Trips per day + Actions
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${r['tripsPerDay']} Perjalanan / Hari',
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: AdminTheme.textPrimary,
                ),
              ),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Titik singgah rute ${r['code']}: ${stops.join(", ")}'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    icon: const Icon(Icons.pin_drop_outlined, size: 12),
                    label: Text(
                      'Titik Singgah (${stops.length})',
                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700),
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
                    onPressed: () => _showAddEditRouteModal(route: r),
                    icon: const Icon(Icons.edit_outlined, size: 12),
                    label: const Text(
                      'Edit Rute',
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
        ],
      ),
    );
  }
}
