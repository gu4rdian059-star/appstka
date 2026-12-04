import 'package:flutter/material.dart';

import '../theme/admin_theme.dart';
import '../widgets/admin_empty_state.dart';
import '../widgets/admin_filter_chips.dart';
import '../widgets/admin_search_bar.dart';
import '../widgets/admin_status_badge.dart';

/// Screen 3: Data Stasiun (Terhubung langsung ke tabel `public.stations` Supabase)
/// Filter wilayah diselaraskan 100% dengan pemilih stasiun User (`StationPickerModal`).
class DataStasiunScreen extends StatefulWidget {
  const DataStasiunScreen({super.key});

  @override
  State<DataStasiunScreen> createState() => _DataStasiunScreenState();
}

class _DataStasiunScreenState extends State<DataStasiunScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedRegion = 'Semua';
  bool _isLoading = true;
  List<AdminStationItem> _stations = [];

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
    _loadStations();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadStations() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    final list = await AdminService.getStations();
    if (!mounted) return;
    setState(() {
      _stations = list;
      _isLoading = false;
    });
  }

  void _showAddEditStationModal({AdminStationItem? station}) {
    final isEdit = station != null;
    final codeCtrl = TextEditingController(text: station?.code ?? '');
    final nameCtrl = TextEditingController(text: station?.name ?? '');
    final cityCtrl = TextEditingController(text: station?.city ?? '');
    String selectedRegion =
        _regionFilters.contains(station?.region)
            ? station!.region
            : 'Jabodetabek';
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
                Text(
                  isEdit ? 'Edit Stasiun' : 'Tambah Stasiun Baru',
                  style: AdminTheme.headingL,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Perubahan stasiun langsung tersinkronisasi ke pemilih stasiun User.',
                  style: TextStyle(fontSize: 11, color: AdminTheme.textSecondary),
                ),
                if (errorMsg != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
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
                const SizedBox(height: 14),
                _buildField(
                  'Kode Stasiun (code) *',
                  codeCtrl,
                  'Misal: GMR, BD, SGU',
                  readOnly: isEdit,
                ),
                const SizedBox(height: 10),
                _buildField(
                  'Nama Stasiun (name) *',
                  nameCtrl,
                  'Misal: Gambir',
                ),
                const SizedBox(height: 10),
                _buildField(
                  'Kota / Kabupaten (city) *',
                  cityCtrl,
                  'Misal: Jakarta Pusat',
                ),
                const SizedBox(height: 12),
                const Text(
                  'Wilayah Operasi (region) *',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _regionFilters
                      .where((r) => r != 'Semua')
                      .map((reg) {
                        final sel = selectedRegion == reg;
                        return ChoiceChip(
                          label: Text(reg),
                          selected: sel,
                          onSelected: (_) =>
                              setModalState(() => selectedRegion = reg),
                          selectedColor: AdminTheme.deepNavy,
                          labelStyle: TextStyle(
                            fontSize: 11,
                            color: sel ? Colors.white : AdminTheme.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        );
                      })
                      .toList(),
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
                                final code = codeCtrl.text.trim().toUpperCase();
                                final name = nameCtrl.text.trim();
                                final city = cityCtrl.text.trim();

                                if (code.isEmpty || code.length > 10) {
                                  setModalState(
                                    () =>
                                        errorMsg =
                                            'Kode Stasiun wajib 2-10 karakter!',
                                  );
                                  return;
                                }
                                if (name.isEmpty || city.isEmpty) {
                                  setModalState(
                                    () =>
                                        errorMsg =
                                            'Nama Stasiun & Kota wajib diisi!',
                                  );
                                  return;
                                }

                                setModalState(() {
                                  isSaving = true;
                                  errorMsg = null;
                                });

                                final item = AdminStationItem(
                                  code: code,
                                  name: name,
                                  city: city,
                                  region: selectedRegion,
                                  createdAt:
                                      station?.createdAt ?? DateTime.now(),
                                );

                                final res = isEdit
                                    ? await AdminService.updateStation(item)
                                    : await AdminService.createStation(item);

                                if (!ctx.mounted) return;
                                if (res.success) {
                                  Navigator.pop(ctx);
                                  await _loadStations();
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
                            : Text(isEdit ? 'Simpan' : 'Tambah Stasiun'),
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

  void _confirmDeleteStation(AdminStationItem s) {
    showDialog(
      context: context,
      builder: (dCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Hapus Stasiun?', style: AdminTheme.headingL),
        content: Text(
          'Hapus stasiun "${s.name} (${s.code})" dari tabel `stations` Supabase?',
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
              final res = await AdminService.deleteStation(s.code);
              await _loadStations();
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(res.message),
                  backgroundColor:
                      res.success ? AdminTheme.deepNavy : AdminTheme.error,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  Widget _buildField(
    String label,
    TextEditingController ctrl,
    String hint, {
    bool readOnly = false,
  }) {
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
          readOnly: readOnly,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: readOnly ? AdminTheme.textMuted : AdminTheme.textPrimary,
          ),
          decoration: AdminTheme.makeInputDecoration(hintText: hint),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = _stations.where((s) {
      final matchesSearch =
          query.isEmpty ||
          s.name.toLowerCase().contains(query) ||
          s.code.toLowerCase().contains(query) ||
          s.city.toLowerCase().contains(query) ||
          s.region.toLowerCase().contains(query);
      if (!matchesSearch) return false;
      if (_selectedRegion == 'Semua') return true;
      return s.region.toLowerCase() == _selectedRegion.toLowerCase();
    }).toList();

    final regionsCount = _stations.map((e) => e.region).toSet().length;

    return RefreshIndicator(
      onRefresh: _loadStations,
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
                      color: AdminTheme.success,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'SUPABASE TABLE • PUBLIC.STATIONS',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: AdminTheme.textSecondary,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
              Text(
                'Total: ${_stations.length} Stasiun',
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
                      'Manajemen Data Stasiun',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: AdminTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$regionsCount Wilayah Operasi (Sinkron Pemilih Stasiun User)',
                      style: const TextStyle(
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
            hintText: 'Cari nama stasiun, kota, kode (GMR, SGU, YK)...',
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
              title: 'Stasiun Tidak Ditemukan',
              description:
                  'Tidak ada stasiun di tabel `stations` yang cocok dengan pencarian atau wilayah.',
              onReset: () {
                setState(() {
                  _searchCtrl.clear();
                  _selectedRegion = 'Semua';
                });
              },
            )
          else
            ...filtered.map(_buildStationCard),
        ],
      ),
    );
  }

  Widget _buildStationCard(AdminStationItem s) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: AdminTheme.elevatedCardDecoration,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AdminTheme.deepNavy,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        s.code,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.name,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: AdminTheme.textPrimary,
                            ),
                          ),
                          Text(
                            '${s.city} • ${s.region}',
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AdminTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const AdminStatusBadge(status: 'Aktif Melayani'),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton.icon(
                onPressed: () => _confirmDeleteStation(s),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 13,
                  color: AdminTheme.error,
                ),
                label: const Text(
                  'Hapus',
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
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: () => _showAddEditStationModal(station: s),
                icon: const Icon(Icons.edit_outlined, size: 13),
                label: const Text(
                  'Edit',
                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminTheme.deepNavy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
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
