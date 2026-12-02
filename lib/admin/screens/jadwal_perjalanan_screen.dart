import 'package:flutter/material.dart';
import '../theme/admin_theme.dart';
import '../widgets/admin_search_bar.dart';
import '../widgets/admin_filter_chips.dart';
import '../widgets/admin_status_badge.dart';
import '../widgets/admin_empty_state.dart';

/// Screen 5: Jadwal Perjalanan (Jadwal Dinas Operasi KA)
class JadwalPerjalananScreen extends StatefulWidget {
  const JadwalPerjalananScreen({super.key});

  @override
  State<JadwalPerjalananScreen> createState() => _JadwalPerjalananScreenState();
}

class _JadwalPerjalananScreenState extends State<JadwalPerjalananScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  int _selectedDateIndex = 0;
  String _selectedStatus = 'Semua Status';

  final List<String> _statusFilters = [
    'Semua Status',
    'Tepat Waktu',
    'Boarding',
    'Terlambat',
    'Persiapan',
  ];

  final List<Map<String, String>> _dates = [
    {'day': 'Sen', 'date': '24 Nov'},
    {'day': 'Sel', 'date': '25 Nov'},
    {'day': 'Rab', 'date': '26 Nov'},
    {'day': 'Kam', 'date': '27 Nov'},
    {'day': 'Jum', 'date': '28 Nov'},
  ];

  final List<Map<String, dynamic>> _schedules = [
    {
      'trainNumber': 'KA 1',
      'trainName': 'Argo Bromo Anggrek',
      'class': 'Eksekutif Stainless Steel',
      'origin': 'Gambir (GMR)',
      'dest': 'Surabaya Pasarturi (SBI)',
      'depTime': '08:20',
      'arrTime': '16:35',
      'duration': '8j 15m',
      'platform': 'Peron 3 Jalur 2',
      'status': 'Tepat Waktu',
      'occupancyPct': 0.96,
      'seats': '384 / 400 Kursi',
    },
    {
      'trainNumber': 'KA 67',
      'trainName': 'Taksaka Pagi',
      'class': 'Eksekutif Hype Trip',
      'origin': 'Gambir (GMR)',
      'dest': 'Yogyakarta (YK)',
      'depTime': '09:10',
      'arrTime': '15:25',
      'duration': '6j 15m',
      'platform': 'Peron 1 Jalur 4',
      'status': 'Boarding',
      'occupancyPct': 1.0,
      'seats': '350 / 350 Kursi (Penuh)',
    },
    {
      'trainNumber': 'KA 38',
      'trainName': 'Argo Parahyangan',
      'class': 'Eksekutif & Luxury',
      'origin': 'Gambir (GMR)',
      'dest': 'Bandung (BD)',
      'depTime': '10:15',
      'arrTime': '13:00',
      'duration': '2j 45m',
      'platform': 'Peron 2 Jalur 1',
      'status': 'Terlambat',
      'occupancyPct': 0.88,
      'seats': '352 / 400 Kursi',
    },
    {
      'trainNumber': 'KA 55',
      'trainName': 'Gajayana',
      'class': 'Eksekutif Compartment',
      'origin': 'Gambir (GMR)',
      'dest': 'Malang Kotabaru (ML)',
      'depTime': '18:40',
      'arrTime': '06:10 (+1)',
      'duration': '11j 30m',
      'platform': 'Peron 4 Jalur 3',
      'status': 'Persiapan',
      'occupancyPct': 0.72,
      'seats': '230 / 320 Kursi',
    },
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showAddEditScheduleModal({Map<String, dynamic>? item}) {
    final isEdit = item != null;
    final trainCtrl = TextEditingController(
      text: item != null ? '${item['trainNumber']} - ${item['trainName']}' : '',
    );
    final depCtrl = TextEditingController(text: item?['depTime'] ?? '');
    final arrCtrl = TextEditingController(text: item?['arrTime'] ?? '');
    final platCtrl = TextEditingController(text: item?['platform'] ?? '');
    String status = item?['status'] ?? 'Tepat Waktu';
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
                  isEdit ? 'Ubah Status & Jadwal KA' : 'Tambah Jadwal Perjalanan KA',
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
                _buildField('Armada Kereta *', trainCtrl, 'KA 1 - Argo Bromo Anggrek'),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _buildField('Jam Berangkat *', depCtrl, '08:20')),
                    const SizedBox(width: 10),
                    Expanded(child: _buildField('Jam Tiba *', arrCtrl, '16:35')),
                  ],
                ),
                const SizedBox(height: 10),
                _buildField('Peron & Jalur', platCtrl, 'Peron 3 Jalur 2'),
                const SizedBox(height: 14),
                const Text(
                  'Status Perjalanan',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: ['Tepat Waktu', 'Boarding', 'Terlambat', 'Persiapan']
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
                          final train = trainCtrl.text.trim();
                          final dep = depCtrl.text.trim();
                          final arr = arrCtrl.text.trim();

                          if (train.isEmpty) {
                            setModalState(() => errorMsg = 'Pilihan armada kereta wajib diisi!');
                            return;
                          }
                          if (dep.isEmpty || arr.isEmpty) {
                            setModalState(() => errorMsg = 'Jam berangkat dan tiba wajib diisi!');
                            return;
                          }

                          Navigator.pop(ctx);
                          setState(() {
                            if (isEdit) {
                              final idx = _schedules.indexOf(item!);
                              if (idx != -1) {
                                _schedules[idx] = {
                                  ...item,
                                  'depTime': dep,
                                  'arrTime': arr,
                                  'platform': platCtrl.text.trim().isNotEmpty
                                      ? platCtrl.text.trim()
                                      : item['platform'],
                                  'status': status,
                                };
                              }
                            } else {
                              final parts = train.split('-');
                              final num = parts.isNotEmpty ? parts.first.trim() : 'KA Baru';
                              final name = parts.length > 1 ? parts.last.trim() : train;
                              _schedules.insert(0, {
                                'trainNumber': num,
                                'trainName': name,
                                'class': 'Eksekutif Stainless Steel',
                                'origin': 'Gambir (GMR)',
                                'dest': 'Surabaya (SBI)',
                                'depTime': dep,
                                'arrTime': arr,
                                'duration': '8j 00m',
                                'platform': platCtrl.text.trim().isNotEmpty
                                    ? platCtrl.text.trim()
                                    : 'Peron 1 Jalur 1',
                                'status': status,
                                'occupancyPct': 0.85,
                                'seats': '340 / 400 Kursi',
                              });
                            }
                          });

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isEdit
                                    ? 'Jadwal KA berhasil diperbarui'
                                    : 'Jadwal perjalanan baru berhasil dijadwalkan',
                              ),
                              backgroundColor: AdminTheme.deepNavy,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        style: AdminTheme.primaryButton,
                        child: Text(isEdit ? 'Simpan' : 'Tambah Jadwal'),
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
    final filtered = _schedules.where((s) {
      final matchesSearch = s['trainNumber'].toString().toLowerCase().contains(query) ||
          s['trainName'].toString().toLowerCase().contains(query) ||
          s['origin'].toString().toLowerCase().contains(query) ||
          s['dest'].toString().toLowerCase().contains(query);
      if (!matchesSearch) return false;
      if (_selectedStatus == 'Semua Status') return true;
      return s['status'] == _selectedStatus;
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
                  'JADWAL DINAS OPERASI KA',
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
              'Realtime Dispatch',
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
                    'Jadwal Perjalanan',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: AdminTheme.textPrimary,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Monitoring Jadwal, Okupansi & Gate Dispatcher',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: AdminTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            ElevatedButton.icon(
              onPressed: () => _showAddEditScheduleModal(),
              icon: const Icon(Icons.add_rounded, size: 15),
              label: const Text(
                'Tambah Jadwal',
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

        // Horizontal Date Selector
        _buildDateSelectorStrip(),

        const SizedBox(height: 12),

        // Search Bar
        AdminSearchBar(
          controller: _searchCtrl,
          hintText: 'Cari nomor KA, nama kereta, atau rute...',
          padding: EdgeInsets.zero,
          onChanged: (_) => setState(() {}),
        ),

        const SizedBox(height: 10),

        // Status Filter Chips
        AdminFilterChips(
          options: _statusFilters,
          selected: _selectedStatus,
          padding: EdgeInsets.zero,
          onSelected: (val) => setState(() => _selectedStatus = val),
        ),

        const SizedBox(height: 14),

        // Schedule Cards List or Empty State
        if (filtered.isEmpty)
          AdminEmptyState(
            title: 'Jadwal KA Tidak Ditemukan',
            description:
                'Tidak ada jadwal perjalanan kereta yang sesuai dengan kata kunci "${_searchCtrl.text}" atau status yang dipilih.',
            onReset: () {
              setState(() {
                _searchCtrl.clear();
                _selectedStatus = 'Semua Status';
              });
            },
          )
        else
          ...filtered.map((s) => _buildScheduleCard(s)),
      ],
    );
  }

  Widget _buildDateSelectorStrip() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(_dates.length, (idx) {
          final isSelected = _selectedDateIndex == idx;
          final d = _dates[idx];

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () => setState(() => _selectedDateIndex = idx),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? AdminTheme.deepNavy : Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected ? AdminTheme.deepNavy : AdminTheme.border,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: AdminTheme.deepNavy.withValues(alpha: 0.2),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Column(
                  children: [
                    Text(
                      d['day']!,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: isSelected ? Colors.white70 : AdminTheme.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      d['date']!,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: isSelected ? Colors.white : AdminTheme.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildScheduleCard(Map<String, dynamic> s) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: AdminTheme.elevatedCardDecoration,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Train Number, Name, Class + Status Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AdminTheme.deepNavy,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        s['trainNumber'],
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s['trainName'],
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: AdminTheme.textPrimary,
                            ),
                          ),
                          Text(
                            s['class'],
                            style: const TextStyle(
                              fontSize: 9.5,
                              color: AdminTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              AdminStatusBadge(status: s['status']),
            ],
          ),

          const SizedBox(height: 12),

          // Schedule Times & Route
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AdminTheme.background,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Departure
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s['depTime'],
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: AdminTheme.textPrimary,
                      ),
                    ),
                    Text(
                      s['origin'],
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AdminTheme.textSecondary,
                      ),
                    ),
                  ],
                ),

                // Arrow with duration
                Column(
                  children: [
                    Text(
                      s['duration'],
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: AdminTheme.orange,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Row(
                      children: [
                        Icon(Icons.arrow_forward_rounded,
                            size: 16, color: AdminTheme.deepNavy),
                      ],
                    ),
                  ],
                ),

                // Arrival
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      s['arrTime'],
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: AdminTheme.textPrimary,
                      ),
                    ),
                    Text(
                      s['dest'],
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AdminTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // Platform & Occupancy
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.meeting_room_outlined, size: 13, color: AdminTheme.deepNavy),
                  const SizedBox(width: 4),
                  Text(
                    s['platform'],
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: AdminTheme.textPrimary,
                    ),
                  ),
                ],
              ),
              Text(
                s['seats'],
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: AdminTheme.textSecondary,
                ),
              ),
            ],
          ),

          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: s['occupancyPct'],
              minHeight: 4,
              backgroundColor: AdminTheme.border,
              valueColor: AlwaysStoppedAnimation<Color>(
                s['occupancyPct'] >= 1.0
                    ? AdminTheme.orange
                    : const Color(0xFF10B981),
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Actions
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Manifest penumpang ${s['trainName']} termuat'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                icon: const Icon(Icons.receipt_outlined, size: 12),
                label: const Text(
                  'Detail Manifest',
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
                onPressed: () => _showAddEditScheduleModal(item: s),
                icon: const Icon(Icons.edit_outlined, size: 12),
                label: const Text(
                  'Edit Jadwal',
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
