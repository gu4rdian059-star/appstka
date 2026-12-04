import 'package:flutter/material.dart';

import '../theme/admin_theme.dart';
import '../widgets/admin_empty_state.dart';
import '../widgets/admin_filter_chips.dart';
import '../widgets/admin_search_bar.dart';

/// Screen 5: Jadwal Perjalanan (Terhubung ke tabel `public.train_schedules` Supabase)
/// Sinkron dengan pencarian jadwal User (Antar Kota, Lokal, Komuter, Bandara).
class JadwalPerjalananScreen extends StatefulWidget {
  const JadwalPerjalananScreen({super.key});

  @override
  State<JadwalPerjalananScreen> createState() => _JadwalPerjalananScreenState();
}

class _JadwalPerjalananScreenState extends State<JadwalPerjalananScreen> {
  final TextEditingController _searchCtrl = TextEditingController();

  bool _isLoading = true;
  String _selectedStatus = 'Semua';
  String _selectedCategory = 'Semua';

  List<TrainScheduleItem> _schedules = [];
  List<AdminTrainItem> _trains = [];
  List<AdminStationItem> _stations = [];

  static const List<String> _statusFilters = [
    'Semua',
    'Tepat Waktu',
    'Boarding',
    'Persiapan',
    'Terlambat',
    'Dibatalkan',
  ];

  static const List<String> _categoryFilters = [
    'Semua',
    'ANTAR_KOTA',
    'LOKAL',
    'KOMUTER',
    'BANDARA',
  ];

  static const List<String> _availableClassChoices = [
    'Eksekutif',
    'Luxury',
    'Bisnis',
    'Ekonomi',
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    final results = await Future.wait([
      AdminService.getTrainSchedules(),
      AdminService.getTrains(),
      AdminService.getStations(),
    ]);

    if (!mounted) return;
    setState(() {
      _schedules = results[0] as List<TrainScheduleItem>;
      _trains = results[1] as List<AdminTrainItem>;
      _stations = results[2] as List<AdminStationItem>;
      _isLoading = false;
    });
  }

  List<TrainScheduleItem> get _filteredSchedules {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _schedules.where((item) {
      if (_selectedStatus != 'Semua' && item.status != _selectedStatus) {
        return false;
      }
      if (_selectedCategory != 'Semua' &&
          item.category.toUpperCase() != _selectedCategory) {
        return false;
      }
      if (q.isEmpty) return true;
      return item.trainNumber.toLowerCase().contains(q) ||
          item.trainName.toLowerCase().contains(q) ||
          item.originCode.toLowerCase().contains(q) ||
          item.originName.toLowerCase().contains(q) ||
          item.destCode.toLowerCase().contains(q) ||
          item.destName.toLowerCase().contains(q) ||
          item.category.toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _changeStatus(TrainScheduleItem item, String newStatus) async {
    if (item.status == newStatus) return;
    final res = await AdminService.updateScheduleStatus(
      id: item.id,
      newStatus: newStatus,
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

  void _showStatusPicker(TrainScheduleItem item) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final statuses = _statusFilters.where((s) => s != 'Semua').toList();
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ubah Status ${item.trainName} (${item.trainNumber})',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AdminTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Jika diubah ke "Dibatalkan", jadwal otomatis disembunyikan di pencarian tiket User.',
                style: TextStyle(fontSize: 12, color: AdminTheme.textSecondary),
              ),
              const SizedBox(height: 12),
              ...statuses.map((st) {
                final selected = item.status == st;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: selected ? AdminTheme.orange : AdminTheme.textMuted,
                  ),
                  title: Align(
                    alignment: Alignment.centerLeft,
                    child: AdminTheme.statusBadge(st),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _changeStatus(item, st);
                  },
                );
              }),
            ],
          ),
        );
      },
    );
  }

  String _computeDurationText(String dep, String arr) {
    final depParts = dep.split(':');
    final arrParts = arr.split(':');
    if (depParts.length < 2 || arrParts.length < 2) return '-';
    final dH = int.tryParse(depParts[0]);
    final dM = int.tryParse(depParts[1]);
    final aH = int.tryParse(arrParts[0]);
    final aM = int.tryParse(arrParts[1]);
    if (dH == null || dM == null || aH == null || aM == null) return '-';

    var diffMin = (aH * 60 + aM) - (dH * 60 + dM);
    if (diffMin <= 0) diffMin += 24 * 60;
    final hrs = diffMin ~/ 60;
    final mins = diffMin % 60;
    return '${hrs}j ${mins}m';
  }

  void _showAddEditScheduleModal({TrainScheduleItem? schedule}) {
    final isEdit = schedule != null;

    String? selectedTrainCode = schedule?.trainNumber;
    if (selectedTrainCode != null &&
        !_trains.any((t) => t.trainCode == selectedTrainCode)) {
      selectedTrainCode = null;
    }

    String? selectedOriginCode = schedule?.originCode;
    if (selectedOriginCode != null &&
        !_stations.any((s) => s.code == selectedOriginCode)) {
      selectedOriginCode = null;
    }

    String? selectedDestCode = schedule?.destCode;
    if (selectedDestCode != null &&
        !_stations.any((s) => s.code == selectedDestCode)) {
      selectedDestCode = null;
    }

    final trainNumberCtrl =
        TextEditingController(text: schedule?.trainNumber ?? '');
    final trainNameCtrl = TextEditingController(text: schedule?.trainName ?? '');
    final depCtrl =
        TextEditingController(text: schedule?.departureTime ?? '08:00');
    final arrCtrl =
        TextEditingController(text: schedule?.arrivalTime ?? '12:30');
    final durationCtrl = TextEditingController(
      text: schedule?.duration ?? '4j 30m',
    );
    final fareCtrl = TextEditingController(
      text: (schedule?.fare ?? 250000).toString(),
    );
    final capacityCtrl = TextEditingController(
      text: (schedule?.capacity ?? 350).toString(),
    );
    final bookedCtrl = TextEditingController(
      text: (schedule?.bookedSeats ?? 0).toString(),
    );

    String category = schedule?.category ?? 'ANTAR_KOTA';
    String status = schedule?.status ?? 'Tepat Waktu';
    final selectedClasses = Set<String>.from(
      schedule?.availableClasses.isNotEmpty == true
          ? schedule!.availableClasses
          : const ['Eksekutif', 'Ekonomi'],
    );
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
            void syncDuration() {
              durationCtrl.text =
                  _computeDurationText(depCtrl.text.trim(), arrCtrl.text.trim());
            }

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
                                ? 'Edit Jadwal Perjalanan'
                                : 'Tambah Jadwal Perjalanan Baru',
                            style: const TextStyle(
                              fontSize: 18,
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
                    if (_trains.isNotEmpty) ...[
                      DropdownButtonFormField<String>(
                        initialValue: selectedTrainCode,
                        isExpanded: true,
                        decoration: AdminTheme.makeInputDecoration(
                          labelText: 'Pilih Armada (public.trains)',
                          hintText: 'Pilih kereta dari master data',
                        ),
                        items: _trains
                            .map(
                              (t) => DropdownMenuItem<String>(
                                value: t.trainCode,
                                child: Text(
                                  '${t.trainCode} • ${t.trainName} (${t.trainType})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val == null) return;
                          final found =
                              _trains.firstWhere((t) => t.trainCode == val);
                          setModalState(() {
                            selectedTrainCode = val;
                            trainNumberCtrl.text = found.trainCode;
                            trainNameCtrl.text = found.trainName;
                            category = found.trainType;
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: trainNumberCtrl,
                            decoration: AdminTheme.makeInputDecoration(
                              labelText: 'No. KA',
                              hintText: 'KA-101',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: trainNameCtrl,
                            decoration: AdminTheme.makeInputDecoration(
                              labelText: 'Nama Kereta',
                              hintText: 'KA Argo Parahyangan',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _categoryFilters.contains(category) &&
                              category != 'Semua'
                          ? category
                          : 'ANTAR_KOTA',
                      decoration: AdminTheme.makeInputDecoration(
                        labelText: 'Kategori Layanan (Menu User)',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'ANTAR_KOTA',
                          child: Text('ANTAR_KOTA (Kereta Antar Kota)'),
                        ),
                        DropdownMenuItem(
                          value: 'LOKAL',
                          child: Text('LOKAL (Kereta Lokal)'),
                        ),
                        DropdownMenuItem(
                          value: 'KOMUTER',
                          child: Text('KOMUTER (KRL Commuter Line)'),
                        ),
                        DropdownMenuItem(
                          value: 'BANDARA',
                          child: Text('BANDARA (KA Bandara)'),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => category = val);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedOriginCode,
                      isExpanded: true,
                      decoration: AdminTheme.makeInputDecoration(
                        labelText: 'Stasiun Asal (public.stations)',
                        hintText: 'Pilih stasiun asal',
                      ),
                      items: _stations
                          .map(
                            (s) => DropdownMenuItem<String>(
                              value: s.code,
                              child: Text(
                                '${s.code} - ${s.name} (${s.city})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        setModalState(() => selectedOriginCode = val);
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedDestCode,
                      isExpanded: true,
                      decoration: AdminTheme.makeInputDecoration(
                        labelText: 'Stasiun Tujuan (public.stations)',
                        hintText: 'Pilih stasiun tujuan',
                      ),
                      items: _stations
                          .map(
                            (s) => DropdownMenuItem<String>(
                              value: s.code,
                              child: Text(
                                '${s.code} - ${s.name} (${s.city})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        setModalState(() => selectedDestCode = val);
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: depCtrl,
                            onChanged: (_) => syncDuration(),
                            decoration: AdminTheme.makeInputDecoration(
                              labelText: 'Berangkat',
                              hintText: '08:00',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: arrCtrl,
                            onChanged: (_) => syncDuration(),
                            decoration: AdminTheme.makeInputDecoration(
                              labelText: 'Tiba',
                              hintText: '12:30',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: durationCtrl,
                            decoration: AdminTheme.makeInputDecoration(
                              labelText: 'Durasi',
                              hintText: '4j 30m',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: fareCtrl,
                            keyboardType: TextInputType.number,
                            decoration: AdminTheme.makeInputDecoration(
                              labelText: 'Tarif Dasar (Rp)',
                              hintText: '250000',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: capacityCtrl,
                            keyboardType: TextInputType.number,
                            decoration: AdminTheme.makeInputDecoration(
                              labelText: 'Kapasitas',
                              hintText: '350',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: bookedCtrl,
                            keyboardType: TextInputType.number,
                            decoration: AdminTheme.makeInputDecoration(
                              labelText: 'Terisi',
                              hintText: '0',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue:
                          _statusFilters.contains(status) && status != 'Semua'
                              ? status
                              : 'Tepat Waktu',
                      decoration: AdminTheme.makeInputDecoration(
                        labelText: 'Status Perjalanan',
                      ),
                      items: _statusFilters
                          .where((s) => s != 'Semua')
                          .map(
                            (s) => DropdownMenuItem(value: s, child: Text(s)),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setModalState(() => status = val);
                      },
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Kelas Tersedia',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AdminTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: _availableClassChoices.map((cls) {
                        final selected = selectedClasses.contains(cls);
                        return FilterChip(
                          label: Text(cls),
                          selected: selected,
                          selectedColor:
                              AdminTheme.orange.withValues(alpha: 0.16),
                          checkmarkColor: AdminTheme.orange,
                          onSelected: (v) {
                            setModalState(() {
                              if (v) {
                                selectedClasses.add(cls);
                              } else if (selectedClasses.length > 1) {
                                selectedClasses.remove(cls);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: AdminTheme.primaryButton,
                        onPressed: saving
                            ? null
                            : () async {
                                final tNum = trainNumberCtrl.text.trim();
                                final tName = trainNameCtrl.text.trim();
                                final oCode = selectedOriginCode ??
                                    schedule?.originCode ??
                                    '';
                                final dCode = selectedDestCode ??
                                    schedule?.destCode ??
                                    '';

                                if (tNum.isEmpty ||
                                    tName.isEmpty ||
                                    oCode.isEmpty ||
                                    dCode.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Nomor KA, nama kereta, stasiun asal, dan tujuan wajib diisi.',
                                      ),
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                  return;
                                }
                                if (oCode == dCode) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Stasiun asal dan tujuan tidak boleh sama.',
                                      ),
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                  return;
                                }

                                final originStation = _stations
                                    .where((s) => s.code == oCode)
                                    .firstOrNull;
                                final destStation = _stations
                                    .where((s) => s.code == dCode)
                                    .firstOrNull;

                                final fareVal =
                                    int.tryParse(fareCtrl.text.trim()) ?? 0;
                                final capVal =
                                    int.tryParse(capacityCtrl.text.trim()) ??
                                        350;
                                final bookedVal =
                                    int.tryParse(bookedCtrl.text.trim()) ?? 0;
                                final availSeats =
                                    (capVal - bookedVal).clamp(0, capVal);

                                setModalState(() => saving = true);

                                final payload = TrainScheduleItem(
                                  id: schedule?.id ?? '',
                                  trainNumber: tNum,
                                  trainName: tName,
                                  category: category,
                                  originCode: oCode,
                                  originName: originStation?.name ??
                                      schedule?.originName ??
                                      oCode,
                                  originCity: originStation?.city ??
                                      schedule?.originCity ??
                                      '',
                                  destCode: dCode,
                                  destName: destStation?.name ??
                                      schedule?.destName ??
                                      dCode,
                                  destCity: destStation?.city ??
                                      schedule?.destCity ??
                                      '',
                                  origin: originStation != null
                                      ? '${originStation.name} (${originStation.code})'
                                      : schedule?.origin ?? oCode,
                                  destination: destStation != null
                                      ? '${destStation.name} (${destStation.code})'
                                      : schedule?.destination ?? dCode,
                                  departureTime: depCtrl.text.trim(),
                                  arrivalTime: arrCtrl.text.trim(),
                                  duration: durationCtrl.text.trim(),
                                  status: status,
                                  capacity: capVal,
                                  bookedSeats: bookedVal,
                                  availableSeats: availSeats,
                                  baseFare: fareVal,
                                  fare: fareVal.toDouble(),
                                  availableClasses: selectedClasses.toList(),
                                );

                                final res = isEdit
                                    ? await AdminService.updateTrainSchedule(
                                        payload,
                                      )
                                    : await AdminService.createTrainSchedule(
                                        payload,
                                      );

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
                                    await _loadData();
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
                                  ? 'Simpan Perubahan Jadwal'
                                  : 'Terbitkan Jadwal ke Database'),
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

  Future<void> _confirmDelete(TrainScheduleItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Jadwal Perjalanan'),
        content: Text(
          'Hapus jadwal ${item.trainName} (${item.trainNumber}) rute ${item.originCode} → ${item.destCode} dari Supabase?',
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
    final res = await AdminService.deleteTrainSchedule(id: item.id);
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
    final filtered = _filteredSchedules;
    final total = _schedules.length;
    final onTime =
        _schedules.where((s) => s.status == 'Tepat Waktu').length;
    final delayed =
        _schedules.where((s) => s.status == 'Terlambat').length;
    final cancelled =
        _schedules.where((s) => s.status == 'Dibatalkan').length;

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
                    Text('Jadwal Perjalanan', style: AdminTheme.headingL),
                    SizedBox(height: 4),
                    Text(
                      'Sumber live tabel public.train_schedules (sinkron ke pencarian tiket User)',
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
              const SizedBox(width: 6),
              ElevatedButton.icon(
                style: AdminTheme.primaryButton,
                onPressed: () => _showAddEditScheduleModal(),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Buat Jadwal'),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Summary KPI row
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildKpiPill(
                  'Total Jadwal',
                  '$total',
                  AdminTheme.deepNavy,
                  Icons.train_rounded,
                ),
                const SizedBox(width: 10),
                _buildKpiPill(
                  'Tepat Waktu',
                  '$onTime',
                  AdminTheme.success,
                  Icons.check_circle_outline,
                ),
                const SizedBox(width: 10),
                _buildKpiPill(
                  'Terlambat',
                  '$delayed',
                  AdminTheme.warning,
                  Icons.schedule_outlined,
                ),
                const SizedBox(width: 10),
                _buildKpiPill(
                  'Dibatalkan',
                  '$cancelled',
                  AdminTheme.error,
                  Icons.cancel_outlined,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          AdminSearchBar(
            controller: _searchCtrl,
            hintText: 'Cari nomor KA, nama kereta, kode/nama stasiun...',
            padding: EdgeInsets.zero,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),

          AdminFilterChips(
            options: _statusFilters,
            selected: _selectedStatus,
            padding: EdgeInsets.zero,
            onSelected: (val) => setState(() => _selectedStatus = val),
          ),
          const SizedBox(height: 8),

          AdminFilterChips(
            options: _categoryFilters,
            selected: _selectedCategory,
            padding: EdgeInsets.zero,
            onSelected: (val) => setState(() => _selectedCategory = val),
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
              title: 'Tidak Ada Jadwal Ditemukan',
              description:
                  'Belum ada data jadwal pada tabel train_schedules atau filter tidak cocok.',
              onReset: () {
                _searchCtrl.clear();
                setState(() {
                  _selectedStatus = 'Semua';
                  _selectedCategory = 'Semua';
                });
              },
            )
          else
            ...filtered.map(_buildScheduleCard),
        ],
      ),
    );
  }

  Widget _buildKpiPill(String label, String val, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: AdminTheme.elevatedCardDecoration,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                val,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AdminTheme.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleCard(TrainScheduleItem item) {
    final occupancy =
        item.capacity > 0 ? (item.bookedSeats / item.capacity).clamp(0.0, 1.0) : 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: AdminTheme.elevatedCardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AdminTheme.deepNavy.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  item.trainNumber,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AdminTheme.deepNavy,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AdminTheme.orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  item.category,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: AdminTheme.orange,
                  ),
                ),
              ),
              const Spacer(),
              AdminTheme.statusBadge(
                item.status,
                isInteractive: true,
                onTap: () => _showStatusPicker(item),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            item.trainName,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AdminTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AdminTheme.background,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AdminTheme.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.departureTime,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AdminTheme.deepNavy,
                        ),
                      ),
                      Text(
                        '${item.originCode} • ${item.originName}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AdminTheme.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 16,
                        color: AdminTheme.orange,
                      ),
                      Text(
                        item.duration,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AdminTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        item.arrivalTime,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AdminTheme.deepNavy,
                        ),
                      ),
                      Text(
                        '${item.destCode} • ${item.destName}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AdminTheme.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Okupansi: ${item.bookedSeats}/${item.capacity} kursi (sisa ${item.availableSeats})',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AdminTheme.textSecondary,
                          ),
                        ),
                        Text(
                          'Rp ${AdminTheme.formatCurrency(item.fare.toDouble())}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AdminTheme.deepNavy,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: occupancy,
                        minHeight: 6,
                        backgroundColor: AdminTheme.border,
                        color: occupancy > 0.85
                            ? AdminTheme.warning
                            : AdminTheme.success,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: item.availableClasses
                      .map(
                        (cls) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AdminTheme.background,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: AdminTheme.border),
                          ),
                          child: Text(
                            cls,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AdminTheme.textSecondary,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              TextButton.icon(
                onPressed: () => _showAddEditScheduleModal(schedule: item),
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('Edit'),
              ),
              IconButton(
                tooltip: 'Hapus Jadwal',
                onPressed: () => _confirmDelete(item),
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
