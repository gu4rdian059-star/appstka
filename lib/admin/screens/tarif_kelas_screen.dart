import 'package:flutter/material.dart';

import '../theme/admin_theme.dart';
import '../widgets/admin_empty_state.dart';
import '../widgets/admin_filter_chips.dart';
import '../widgets/admin_search_bar.dart';

/// Screen 6: Tarif & Kelas (Terhubung ke kolom `fare`, `base_fare`, `available_classes`,
/// dan `category` di tabel `public.train_schedules` Supabase).
class TarifKelasScreen extends StatefulWidget {
  const TarifKelasScreen({super.key});

  @override
  State<TarifKelasScreen> createState() => _TarifKelasScreenState();
}

class _TarifKelasScreenState extends State<TarifKelasScreen> {
  final TextEditingController _searchCtrl = TextEditingController();

  bool _isLoading = true;
  String _selectedClass = 'Semua';
  List<TrainScheduleItem> _schedules = [];

  static const List<String> _classFilters = [
    'Semua',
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
    final items = await AdminService.getTrainSchedules();
    if (!mounted) return;
    setState(() {
      _schedules = items;
      _isLoading = false;
    });
  }

  List<TrainScheduleItem> get _filteredSchedules {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _schedules.where((item) {
      if (_selectedClass != 'Semua') {
        final hasClass = item.availableClasses
            .any((c) => c.toLowerCase() == _selectedClass.toLowerCase());
        if (!hasClass) return false;
      }
      if (q.isEmpty) return true;
      return item.trainNumber.toLowerCase().contains(q) ||
          item.trainName.toLowerCase().contains(q) ||
          item.originCode.toLowerCase().contains(q) ||
          item.destCode.toLowerCase().contains(q) ||
          item.category.toLowerCase().contains(q);
    }).toList();
  }

  void _showEditTariffModal(TrainScheduleItem item) {
    final fareCtrl = TextEditingController(text: item.fare.toString());
    String category = item.category;
    final classes = Set<String>.from(
      item.availableClasses.isNotEmpty
          ? item.availableClasses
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
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Atur Tarif & Kelas • ${item.trainNumber}',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: AdminTheme.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${item.trainName} (${item.originCode} → ${item.destCode})',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AdminTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: fareCtrl,
                      keyboardType: TextInputType.number,
                      decoration: AdminTheme.makeInputDecoration(
                        labelText: 'Tarif Dasar / Fare (Rp)',
                        hintText: 'Contoh: 250000',
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: const [
                        'ANTAR_KOTA',
                        'LOKAL',
                        'KOMUTER',
                        'BANDARA',
                      ].contains(category)
                          ? category
                          : 'ANTAR_KOTA',
                      decoration: AdminTheme.makeInputDecoration(
                        labelText: 'Kategori Layanan',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'ANTAR_KOTA',
                          child: Text('ANTAR_KOTA'),
                        ),
                        DropdownMenuItem(
                          value: 'LOKAL',
                          child: Text('LOKAL'),
                        ),
                        DropdownMenuItem(
                          value: 'KOMUTER',
                          child: Text('KOMUTER'),
                        ),
                        DropdownMenuItem(
                          value: 'BANDARA',
                          child: Text('BANDARA'),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) setModalState(() => category = v);
                      },
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Kelas Tersedia di Pencarian User',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AdminTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: const [
                        'Eksekutif',
                        'Luxury',
                        'Bisnis',
                        'Ekonomi',
                      ].map((cls) {
                        final selected = classes.contains(cls);
                        return FilterChip(
                          label: Text(cls),
                          selected: selected,
                          selectedColor:
                              AdminTheme.orange.withValues(alpha: 0.16),
                          checkmarkColor: AdminTheme.orange,
                          onSelected: (v) {
                            setModalState(() {
                              if (v) {
                                classes.add(cls);
                              } else if (classes.length > 1) {
                                classes.remove(cls);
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
                                final parsedFare =
                                    int.tryParse(fareCtrl.text.trim());
                                if (parsedFare == null || parsedFare < 0) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Masukkan nominal tarif yang valid.',
                                      ),
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                  return;
                                }

                                setModalState(() => saving = true);
                                final res =
                                    await AdminService.updateScheduleTariffAndClasses(
                                  id: item.id,
                                  newFare: parsedFare,
                                  availableClasses: classes.toList(),
                                  category: category,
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
                              : 'Simpan Tarif & Kelas ke Supabase',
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

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredSchedules;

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
                    Text('Tarif & Kelas Kereta', style: AdminTheme.headingL),
                    SizedBox(height: 4),
                    Text(
                      'Pengaturan harga dasar & kelas pada public.train_schedules (langsung tampil di hasil cari User)',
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
            ],
          ),
          const SizedBox(height: 16),

          // Live class summary cards computed from train_schedules
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: const [
                'Eksekutif',
                'Luxury',
                'Bisnis',
                'Ekonomi',
              ].map((cls) {
                final matching = _schedules.where(
                  (s) => s.availableClasses
                      .any((c) => c.toLowerCase() == cls.toLowerCase()),
                );
                final count = matching.length;
                final avgFare = count == 0
                    ? 0.0
                    : matching.fold<double>(0.0, (sum, e) => sum + e.fare) /
                        count;
                return Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: _buildClassSummaryCard(cls, count, avgFare),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),

          AdminSearchBar(
            controller: _searchCtrl,
            hintText: 'Cari nama kereta, nomor KA, atau stasiun...',
            padding: EdgeInsets.zero,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),

          AdminFilterChips(
            options: _classFilters,
            selected: _selectedClass,
            padding: EdgeInsets.zero,
            onSelected: (v) => setState(() => _selectedClass = v),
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
              title: 'Tidak Ada Data Tarif',
              description:
                  'Tidak ada jadwal pada public.train_schedules yang cocok dengan kelas/pencarian.',
              onReset: () {
                _searchCtrl.clear();
                setState(() => _selectedClass = 'Semua');
              },
            )
          else
            ...filtered.map(_buildTariffCard),
        ],
      ),
    );
  }

  Widget _buildClassSummaryCard(
    String className,
    int scheduleCount,
    double avgFare,
  ) {
    final Color accent;
    switch (className) {
      case 'Luxury':
        accent = const Color(0xFFD97706);
        break;
      case 'Eksekutif':
        accent = AdminTheme.deepNavy;
        break;
      case 'Bisnis':
        accent = AdminTheme.orange;
        break;
      default:
        accent = AdminTheme.success;
    }

    return Container(
      width: 175,
      padding: const EdgeInsets.all(14),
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
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  className,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '$scheduleCount KA',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AdminTheme.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            avgFare > 0
                ? 'Rp ${AdminTheme.formatCompactCurrency(avgFare)}'
                : 'Belum ada',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AdminTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Rata-rata tarif dasar',
            style: TextStyle(
              fontSize: 11,
              color: AdminTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTariffCard(TrainScheduleItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: AdminTheme.elevatedCardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${item.trainName} (${item.trainNumber})',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AdminTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${item.originCode} → ${item.destCode} • ${item.category} • ${item.departureTime} - ${item.arrivalTime}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AdminTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'Tarif Dasar',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: AdminTheme.textMuted,
                    ),
                  ),
                  Text(
                    'Rp ${AdminTheme.formatCurrency(item.fare.toDouble())}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AdminTheme.deepNavy,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: item.availableClasses.map((cls) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AdminTheme.background,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AdminTheme.border),
                      ),
                      child: Text(
                        cls,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AdminTheme.deepNavy,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              OutlinedButton.icon(
                style: AdminTheme.outlinedButton,
                onPressed: () => _showEditTariffModal(item),
                icon: const Icon(Icons.tune_rounded, size: 16),
                label: const Text('Atur Tarif'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
