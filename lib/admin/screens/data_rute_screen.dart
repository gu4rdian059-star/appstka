import 'package:flutter/material.dart';

import '../theme/admin_theme.dart';
import '../widgets/admin_empty_state.dart';
import '../widgets/admin_filter_chips.dart';
import '../widgets/admin_search_bar.dart';

/// Screen 4: Data Rute & Koridor (Terhubung ke `public.train_schedules` & `public.stations`).
/// Setiap rute yang dibuat langsung menambah jadwal koridor baru yang bisa dicari User.
class DataRuteScreen extends StatefulWidget {
  const DataRuteScreen({super.key});

  @override
  State<DataRuteScreen> createState() => _DataRuteScreenState();
}

class _DataRuteScreenState extends State<DataRuteScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedRegion = 'Semua';
  bool _isLoading = true;
  List<AdminRouteCorridorItem> _routes = [];
  List<AdminStationItem> _stations = [];
  List<AdminTrainItem> _trains = [];

  final List<String> _regionFilters = const [
    'Semua',
    'Jabodetabek',
    'Jawa Barat',
    'Banten',
    'Jawa Tengah & DIY',
    'Jawa Timur',
    'Sumatera',
  ];

  @override
  void initState() {
    super.initState();
    _loadRoutes();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadRoutes() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    final res = await Future.wait([
      AdminService.getRouteCorridors(),
      AdminService.getStations(),
      AdminService.getTrains(),
    ]);
    if (!mounted) return;
    setState(() {
      _routes = res[0] as List<AdminRouteCorridorItem>;
      _stations = res[1] as List<AdminStationItem>;
      _trains = res[2] as List<AdminTrainItem>;
      _isLoading = false;
    });
  }

  void _showCreateRouteModal() {
    if (_stations.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Minimal harus ada 2 stasiun di tabel stations.'),
          backgroundColor: AdminTheme.error,
        ),
      );
      return;
    }

    AdminStationItem originSt = _stations.first;
    AdminStationItem destSt = _stations[1];
    AdminTrainItem? selectedTrain = _trains.isNotEmpty ? _trains.first : null;
    final trainNumCtrl = TextEditingController(
      text: selectedTrain?.trainCode ?? 'KA 101',
    );
    final trainNameCtrl = TextEditingController(
      text: selectedTrain?.trainName ?? 'KA Ekspres Nusantara',
    );
    final depCtrl = TextEditingController(text: '08:00 WIB');
    final arrCtrl = TextEditingController(text: '12:30 WIB');
    final durCtrl = TextEditingController(text: '4j 30m');
    final fareCtrl = TextEditingController(text: '250000');
    bool isSaving = false;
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
                const Text('Buat Koridor Rute Baru', style: AdminTheme.headingL),
                const SizedBox(height: 4),
                const Text(
                  'Menyimpan rute & jadwal perdana ke tabel `train_schedules` Supabase.',
                  style: TextStyle(fontSize: 11, color: AdminTheme.textSecondary),
                ),
                if (errorMsg != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    errorMsg!,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AdminTheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                const Text(
                  'Stasiun Asal (dari tabel stations)',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 5),
                DropdownButtonFormField<AdminStationItem>(
                  initialValue: originSt,
                  isExpanded: true,
                  decoration: AdminTheme.inputDecoration,
                  items: _stations
                      .map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text(
                            '${s.name} (${s.code}) - ${s.city}',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setModalState(() => originSt = val);
                  },
                ),
                const SizedBox(height: 10),
                const Text(
                  'Stasiun Tujuan (dari tabel stations)',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 5),
                DropdownButtonFormField<AdminStationItem>(
                  initialValue: destSt,
                  isExpanded: true,
                  decoration: AdminTheme.inputDecoration,
                  items: _stations
                      .map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text(
                            '${s.name} (${s.code}) - ${s.city}',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setModalState(() => destSt = val);
                  },
                ),
                const SizedBox(height: 10),
                if (_trains.isNotEmpty) ...[
                  const Text(
                    'Pilih Armada Kereta (tabel trains)',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 5),
                  DropdownButtonFormField<AdminTrainItem>(
                    initialValue: selectedTrain,
                    isExpanded: true,
                    decoration: AdminTheme.inputDecoration,
                    items: _trains
                        .map(
                          (t) => DropdownMenuItem(
                            value: t,
                            child: Text(
                              '${t.trainCode} • ${t.trainName}',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setModalState(() {
                          selectedTrain = val;
                          trainNumCtrl.text = val.trainCode;
                          trainNameCtrl.text = val.trainName;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                ],
                Row(
                  children: [
                    Expanded(
                      child: _buildField('No. KA *', trainNumCtrl, 'KA 101'),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildField(
                        'Nama KA *',
                        trainNameCtrl,
                        'Argo Ekspres',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _buildField('Berangkat *', depCtrl, '08:00 WIB'),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildField('Tiba *', arrCtrl, '12:30 WIB'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _buildField('Durasi *', durCtrl, '4j 30m'),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildField('Tarif Dasar (Rp) *', fareCtrl, '250000'),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: isSaving ? null : () => Navigator.pop(ctx),
                        style: AdminTheme.outlinedButton,
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: isSaving
                            ? null
                            : () async {
                                if (originSt.code == destSt.code) {
                                  setModalState(
                                    () =>
                                        errorMsg =
                                            'Stasiun asal dan tujuan tidak boleh sama!',
                                  );
                                  return;
                                }
                                final fareVal =
                                    int.tryParse(
                                      fareCtrl.text.replaceAll(
                                        RegExp(r'[^0-9]'),
                                        '',
                                      ),
                                    ) ??
                                    0;
                                if (fareVal <= 0) {
                                  setModalState(
                                    () => errorMsg = 'Tarif dasar wajib > 0!',
                                  );
                                  return;
                                }

                                setModalState(() {
                                  isSaving = true;
                                  errorMsg = null;
                                });

                                final id =
                                    'SCH-${DateTime.now().millisecondsSinceEpoch.toString().substring(6)}';
                                final sched = TrainScheduleItem(
                                  id: id,
                                  trainNumber: trainNumCtrl.text.trim(),
                                  trainName: trainNameCtrl.text.trim(),
                                  category: 'Eksekutif',
                                  originCode: originSt.code,
                                  originName: originSt.name,
                                  originCity: originSt.city,
                                  destCode: destSt.code,
                                  destName: destSt.name,
                                  destCity: destSt.city,
                                  origin: '${originSt.name} (${originSt.code})',
                                  destination: '${destSt.name} (${destSt.code})',
                                  departureTime: depCtrl.text.trim(),
                                  arrivalTime: arrCtrl.text.trim(),
                                  duration: durCtrl.text.trim(),
                                  status: 'Tepat Waktu',
                                  capacity: 500,
                                  bookedSeats: 0,
                                  availableSeats: 50,
                                  baseFare: fareVal,
                                  fare: fareVal.toDouble(),
                                  availableClasses: const ['Eksekutif', 'Ekonomi'],
                                );

                                final res =
                                    await AdminService.createTrainSchedule(sched);
                                if (!ctx.mounted) return;
                                if (res.success) {
                                  Navigator.pop(ctx);
                                  await _loadRoutes();
                                  if (!mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(res.message),
                                      backgroundColor: AdminTheme.deepNavy,
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                } else {
                                  setModalState(() {
                                    isSaving = false;
                                    errorMsg = res.message;
                                  });
                                }
                              },
                        style: AdminTheme.primaryButton,
                        child: isSaving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Simpan Rute'),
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

  void _confirmDeleteRoute(AdminRouteCorridorItem r) {
    showDialog(
      context: context,
      builder: (dCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Hapus Koridor Rute?', style: AdminTheme.headingL),
        content: Text(
          'Hapus ${r.tripsCount} jadwal pada koridor ${r.originCode} → ${r.destCode} dari tabel `train_schedules`?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AdminTheme.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.pop(dCtx);
              for (final id in r.scheduleIds) {
                await AdminService.deleteTrainSchedule(id: id);
              }
              await _loadRoutes();
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Koridor ${r.originCode} → ${r.destCode} dihapus dari train_schedules.',
                  ),
                  backgroundColor: AdminTheme.deepNavy,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: const Text('Hapus Rute'),
          ),
        ],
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
    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = _routes.where((r) {
      final matchesSearch =
          query.isEmpty ||
          r.originCode.toLowerCase().contains(query) ||
          r.originName.toLowerCase().contains(query) ||
          r.destCode.toLowerCase().contains(query) ||
          r.destName.toLowerCase().contains(query) ||
          r.trainNames.any((n) => n.toLowerCase().contains(query));
      if (!matchesSearch) return false;
      if (_selectedRegion == 'Semua') return true;
      return r.region.toLowerCase() == _selectedRegion.toLowerCase();
    }).toList();

    final totalTrips = _routes.fold<int>(0, (sum, r) => sum + r.tripsCount);

    return RefreshIndicator(
      onRefresh: _loadRoutes,
      color: AdminTheme.orange,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
        children: [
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
                    'SUPABASE • TRAIN_SCHEDULES + STATIONS',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: AdminTheme.textSecondary,
                      letterSpacing: 0.6,
                    ),
                  ),
                ],
              ),
              Text(
                '${_routes.length} Koridor',
                style: const TextStyle(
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Manajemen Data Rute',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: AdminTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_routes.length} Koridor Aktif • $totalTrips Perjalanan Terjadwal',
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AdminTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: _showCreateRouteModal,
                icon: const Icon(Icons.add_rounded, size: 15),
                label: const Text(
                  'Buat Rute',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminTheme.deepNavy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 0,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          AdminSearchBar(
            controller: _searchCtrl,
            hintText: 'Cari stasiun asal/tujuan atau nama kereta...',
            padding: EdgeInsets.zero,
            onChanged: (_) => setState(() {}),
          ),

          const SizedBox(height: 10),

          AdminFilterChips(
            options: _regionFilters,
            selected: _selectedRegion,
            padding: EdgeInsets.zero,
            onSelected: (val) => setState(() => _selectedRegion = val),
          ),

          const SizedBox(height: 14),

          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: CircularProgressIndicator(color: AdminTheme.deepNavy),
              ),
            )
          else if (filtered.isEmpty)
            AdminEmptyState(
              title: 'Rute Tidak Ditemukan',
              description:
                  'Belum ada rute perjalanan yang cocok pada tabel `train_schedules`.',
              onReset: () {
                setState(() {
                  _searchCtrl.clear();
                  _selectedRegion = 'Semua';
                });
              },
            )
          else
            ...filtered.map(_buildRouteCard),
        ],
      ),
    );
  }

  Widget _buildRouteCard(AdminRouteCorridorItem r) {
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
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AdminTheme.deepNavy,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      r.corridorKey,
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    r.region.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: AdminTheme.deepNavy,
                    ),
                  ),
                ],
              ),
              Text(
                '${r.tripsCount} Jadwal',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: AdminTheme.orange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.originName,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AdminTheme.textPrimary,
                      ),
                    ),
                    Text(
                      '${r.originCode} • ${r.originCity}',
                      style: const TextStyle(
                        fontSize: 10,
                        color: AdminTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Column(
                  children: [
                    Text(
                      r.duration,
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: AdminTheme.orange,
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 16,
                      color: AdminTheme.deepNavy,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      r.destName,
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AdminTheme.textPrimary,
                      ),
                    ),
                    Text(
                      '${r.destCode} • ${r.destCity}',
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AdminTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AdminTheme.background,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Text(
                  'KERETA: ',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: AdminTheme.textMuted,
                  ),
                ),
                Expanded(
                  child: Text(
                    r.trainNames.join(' • '),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Mulai ${AdminTheme.formatRupiah(r.minFare.toDouble())}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AdminTheme.deepNavy,
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _confirmDeleteRoute(r),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 13,
                  color: AdminTheme.error,
                ),
                label: const Text(
                  'Hapus Rute',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: AdminTheme.error,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  side: const BorderSide(color: Color(0xFFFECACA)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
