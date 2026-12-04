import 'package:flutter/material.dart';

import '../theme/admin_theme.dart';
import '../widgets/admin_empty_state.dart';
import '../widgets/admin_filter_chips.dart';
import '../widgets/admin_search_bar.dart';
import '../widgets/admin_status_badge.dart';

/// Screen 2: Data Kereta Api (Terhubung langsung ke tabel `public.trains` Supabase)
/// Sinkron dengan menu User: Antar Kota, Lokal, Komuter, Bandara & Katalog KA.
class DataKeretaScreen extends StatefulWidget {
  const DataKeretaScreen({super.key});

  @override
  State<DataKeretaScreen> createState() => _DataKeretaScreenState();
}

class _DataKeretaScreenState extends State<DataKeretaScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedFilter = 'Semua';
  bool _isLoading = true;
  List<AdminTrainItem> _trains = [];

  final List<String> _filters = const [
    'Semua',
    'ANTAR_KOTA',
    'LOKAL',
    'KOMUTER',
    'BANDARA',
    'Nonaktif',
  ];

  @override
  void initState() {
    super.initState();
    _loadTrains();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadTrains() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    final list = await AdminService.getTrains();
    if (!mounted) return;
    setState(() {
      _trains = list;
      _isLoading = false;
    });
  }

  void _showAddEditTrainModal({AdminTrainItem? train}) {
    final isEdit = train != null;
    final codeCtrl = TextEditingController(text: train?.trainCode ?? '');
    final nameCtrl = TextEditingController(text: train?.trainName ?? '');
    final descCtrl = TextEditingController(text: train?.description ?? '');
    String trainType = train?.trainType ?? 'ANTAR_KOTA';
    bool isActive = train?.isActive ?? true;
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isEdit ? 'Edit Data Kereta Api' : 'Tambah Armada Kereta',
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          color: Color(0xFFDC2626),
                          size: 16,
                        ),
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
                _buildField(
                  'Kode Kereta (train_code) *',
                  codeCtrl,
                  'Misal: KA-ARGO-WILIS',
                ),
                const SizedBox(height: 10),
                _buildField(
                  'Nama Kereta Api (train_name) *',
                  nameCtrl,
                  'Misal: KA Argo Wilis',
                ),
                const SizedBox(height: 10),
                _buildField(
                  'Deskripsi Layanan (description)',
                  descCtrl,
                  'Misal: Eksekutif & Panoramic Bandung - Surabaya',
                ),
                const SizedBox(height: 14),
                const Text(
                  'Jenis Layanan (Sinkron Menu User)',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: ['ANTAR_KOTA', 'LOKAL', 'KOMUTER', 'BANDARA']
                      .map((tp) {
                        final sel = trainType == tp;
                        return ChoiceChip(
                          label: Text(tp),
                          selected: sel,
                          onSelected: (_) =>
                              setModalState(() => trainType = tp),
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
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Status Armada Aktif (is_active)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AdminTheme.textPrimary,
                    ),
                  ),
                  subtitle: const Text(
                    'Kereta aktif muncul di Katalog & Pencarian User',
                    style: TextStyle(fontSize: 10.5),
                  ),
                  value: isActive,
                  activeThumbColor: AdminTheme.deepNavy,
                  onChanged: (val) => setModalState(() => isActive = val),
                ),
                const SizedBox(height: 16),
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
                                final desc = descCtrl.text.trim();

                                if (code.isEmpty) {
                                  setModalState(
                                    () => errorMsg = 'Kode Kereta wajib diisi!',
                                  );
                                  return;
                                }
                                if (name.isEmpty) {
                                  setModalState(
                                    () =>
                                        errorMsg = 'Nama Kereta wajib diisi!',
                                  );
                                  return;
                                }

                                setModalState(() {
                                  isSaving = true;
                                  errorMsg = null;
                                });

                                final item = AdminTrainItem(
                                  id: train?.id ?? '',
                                  trainCode: code,
                                  trainName: name,
                                  trainType: trainType,
                                  description: desc,
                                  isActive: isActive,
                                  createdAt: train?.createdAt ?? DateTime.now(),
                                );

                                final res = isEdit
                                    ? await AdminService.updateTrain(item)
                                    : await AdminService.createTrain(item);

                                if (!ctx.mounted) return;
                                if (res.success) {
                                  Navigator.pop(ctx);
                                  await _loadTrains();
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
                            : Text(
                                isEdit ? 'Simpan Perubahan' : 'Tambah Armada',
                              ),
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

  void _confirmDeleteTrain(AdminTrainItem train) {
    showDialog(
      context: context,
      builder: (dCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Hapus Data Kereta?', style: AdminTheme.headingL),
        content: Text(
          'Hapus "${train.trainName}" (${train.trainCode}) secara permanen dari tabel Supabase `trains`?',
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
              final res = await AdminService.deleteTrain(
                train.id,
                label: '${train.trainCode} - ${train.trainName}',
              );
              await _loadTrains();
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
    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = _trains.where((t) {
      final matchesSearch =
          query.isEmpty ||
          t.trainName.toLowerCase().contains(query) ||
          t.trainCode.toLowerCase().contains(query) ||
          t.description.toLowerCase().contains(query);
      if (!matchesSearch) return false;
      if (_selectedFilter == 'Semua') return true;
      if (_selectedFilter == 'Nonaktif') return !t.isActive;
      return t.trainType.toUpperCase() == _selectedFilter.toUpperCase();
    }).toList();

    final activeCount = _trains.where((t) => t.isActive).length;
    final inactiveCount = _trains.length - activeCount;

    return RefreshIndicator(
      onRefresh: _loadTrains,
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
                    'SUPABASE TABLE • PUBLIC.TRAINS',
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
                child: Text(
                  '${_trains.length} Unit di DB',
                  style: const TextStyle(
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Manajemen Data Kereta',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: AdminTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$activeCount Aktif • $inactiveCount Nonaktif (Sinkron Katalog KA User)',
                      style: const TextStyle(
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
            hintText: 'Cari kode KA, nama kereta, atau deskripsi...',
            padding: EdgeInsets.zero,
            onChanged: (_) => setState(() {}),
          ),

          const SizedBox(height: 10),

          AdminFilterChips(
            options: _filters,
            selected: _selectedFilter,
            padding: EdgeInsets.zero,
            onSelected: (val) => setState(() => _selectedFilter = val),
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
              title: 'Armada Tidak Ditemukan',
              description:
                  'Tidak ada data kereta di tabel `trains` yang sesuai filter atau kata kunci.',
              onReset: () {
                setState(() {
                  _searchCtrl.clear();
                  _selectedFilter = 'Semua';
                });
              },
            )
          else
            ...filtered.map(_buildTrainCard),
        ],
      ),
    );
  }

  Widget _buildTrainCard(AdminTrainItem train) {
    final statusLabel = train.isActive ? 'Aktif Operasional' : 'Non-aktif';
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
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AdminTheme.deepNavy,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        train.trainCode,
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AdminTheme.orange.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        train.trainType,
                        style: const TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          color: AdminTheme.orange,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              AdminStatusBadge(status: statusLabel),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            train.trainName,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w900,
              color: AdminTheme.textPrimary,
            ),
          ),
          if (train.description.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              train.description,
              style: const TextStyle(
                fontSize: 11,
                color: AdminTheme.textSecondary,
                height: 1.35,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton.icon(
                onPressed: () => _confirmDeleteTrain(train),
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
                onPressed: () => _showAddEditTrainModal(train: train),
                icon: const Icon(Icons.edit_outlined, size: 13),
                label: const Text(
                  'Edit Data',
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
