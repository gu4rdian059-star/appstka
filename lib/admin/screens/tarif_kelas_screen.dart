import 'package:flutter/material.dart';
import '../theme/admin_theme.dart';
import '../widgets/admin_filter_chips.dart';
import '../widgets/admin_empty_state.dart';

/// Screen 6: Tarif & Kelas Tiket (Regulasi Tarif & Kelas Layanan Tiket)
class TarifKelasScreen extends StatefulWidget {
  const TarifKelasScreen({super.key});

  @override
  State<TarifKelasScreen> createState() => _TarifKelasScreenState();
}

class _TarifKelasScreenState extends State<TarifKelasScreen> {
  String _selectedClassFilter = 'Semua Kelas (4)';

  final List<String> _classFilters = [
    'Semua Kelas (4)',
    'Eksekutif SS',
    'Luxury Sleeper',
    'Ekonomi Premium',
  ];

  final List<Map<String, dynamic>> _ticketClasses = [
    {
      'name': 'Eksekutif Stainless Steel',
      'code': 'IF-15',
      'status': 'Aktif',
      'icon': Icons.airline_seat_recline_extra_rounded,
      'specs': 'Formasi 2-2 • Legrest • Reclining 135°',
      'tbb': 'Rp 360.000',
      'tba': 'Rp 750.000',
      'effectiveFare': 'Rp 580.000',
      'filterCategory': 'Eksekutif SS',
    },
    {
      'name': 'Luxury Compartment Suites',
      'code': 'LR',
      'status': 'Aktif',
      'icon': Icons.king_bed_rounded,
      'specs': 'Private Pod • Reclining 180° • In-Train Meal',
      'tbb': 'Rp 1.250.000',
      'tba': 'Rp 2.400.000',
      'effectiveFare': 'Rp 1.950.000',
      'filterCategory': 'Luxury Sleeper',
    },
    {
      'name': 'Ekonomi Premium New Gen',
      'code': 'K3-NG',
      'status': 'Aktif',
      'icon': Icons.chair_rounded,
      'specs': 'Formasi 2-2 Individual Reclining Seat',
      'tbb': 'Rp 150.000',
      'tba': 'Rp 320.000',
      'effectiveFare': 'Rp 220.000',
      'filterCategory': 'Ekonomi Premium',
    },
    {
      'name': 'Bisnis New Image',
      'code': 'K2-NI',
      'status': 'Aktif',
      'icon': Icons.event_seat_rounded,
      'specs': 'Formasi 2-2 • Footrest & Lampu Baca',
      'tbb': 'Rp 210.000',
      'tba': 'Rp 450.000',
      'effectiveFare': 'Rp 310.000',
      'filterCategory': 'Eksekutif SS',
    },
  ];

  void _showEditFareModal(Map<String, dynamic> c) {
    final fareCtrl = TextEditingController(
      text: c['effectiveFare'].toString().replaceAll(RegExp(r'[^0-9]'), ''),
    );
    double dynamicMultiplier = 1.15;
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
                'Konfigurasi Dynamic Pricing',
                style: AdminTheme.headingL,
              ),
              const SizedBox(height: 4),
              Text(
                '${c['name']} (${c['code']})',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AdminTheme.deepNavy,
                ),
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

              // Boundary Box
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
                          const Text(
                            'BATAS BAWAH (TBB)',
                            style: TextStyle(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w700,
                              color: AdminTheme.textMuted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            c['tbb'],
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AdminTheme.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(width: 1, height: 28, color: AdminTheme.border),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'BATAS ATAS (TBA)',
                              style: TextStyle(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w700,
                                color: AdminTheme.textMuted,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              c['tba'],
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AdminTheme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              const Text(
                'Tarif Efektif Saat Ini (Rupiah)',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 5),
              TextField(
                controller: fareCtrl,
                keyboardType: TextInputType.number,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AdminTheme.deepNavy,
                ),
                decoration: AdminTheme.makeInputDecoration(
                  hintText: 'Masukkan nominal tarif',
                  prefixIcon: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    child: Text(
                      'Rp',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AdminTheme.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Faktor Demand Weekend / Libur',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    '${(dynamicMultiplier * 100).toInt()}%',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AdminTheme.orange,
                    ),
                  ),
                ],
              ),
              Slider(
                value: dynamicMultiplier,
                min: 1.0,
                max: 1.5,
                divisions: 10,
                activeColor: AdminTheme.orange,
                onChanged: (val) {
                  setModalState(() {
                    dynamicMultiplier = val;
                  });
                },
              ),

              const SizedBox(height: 16),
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
                        final raw = fareCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
                        final val = int.tryParse(raw) ?? 0;
                        final tbb = int.tryParse(c['tbb'].replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
                        final tba = int.tryParse(c['tba'].replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

                        if (val <= 0) {
                          setModalState(() => errorMsg = 'Nominal tarif wajib diisi!');
                          return;
                        }
                        if (val < tbb) {
                          setModalState(() => errorMsg = 'Tarif tidak boleh kurang dari Batas Bawah (${c['tbb']})!');
                          return;
                        }
                        if (val > tba) {
                          setModalState(() => errorMsg = 'Tarif melebihi Batas Atas PM 64 (${c['tba']})!');
                          return;
                        }

                        Navigator.pop(ctx);
                        setState(() {
                          c['effectiveFare'] = AdminTheme.formatRupiah(val.toDouble());
                        });

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Tarif ${c['name']} berhasil diperbarui menjadi ${c['effectiveFare']}',
                            ),
                            backgroundColor: AdminTheme.deepNavy,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      style: AdminTheme.primaryButton,
                      child: const Text('Simpan Tarif'),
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

  @override
  Widget build(BuildContext context) {
    final filtered = _ticketClasses.where((c) {
      if (_selectedClassFilter.startsWith('Semua')) return true;
      return c['filterCategory'] == _selectedClassFilter;
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
      children: [
        // Subheader badges row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: AdminTheme.deepNavy.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'REGULASI TARIF & KELAS',
                    style: TextStyle(
                      fontSize: 8.5,
                      fontWeight: FontWeight.w800,
                      color: AdminTheme.deepNavy,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: AdminTheme.background,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AdminTheme.border),
                  ),
                  child: const Text(
                    'PM No. 64 Kemenhub',
                    style: TextStyle(
                      fontSize: 8.5,
                      fontWeight: FontWeight.w700,
                      color: AdminTheme.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: AdminTheme.orange.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'Dynamic Active',
                style: TextStyle(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w800,
                  color: AdminTheme.orange,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 8),

        const Text(
          'Tarif & Kelas Layanan Tiket',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: AdminTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        const Text(
          'Penetapan batas tarif resmi TBA/TBB serta konfigurasi dynamic pricing korelasi rute.',
          style: TextStyle(
            fontSize: 11,
            color: AdminTheme.textSecondary,
            height: 1.35,
          ),
        ),

        const SizedBox(height: 14),

        // 2 KPI Cards Row (Kelas Layanan: 4 Kategori, Tarif Rata-rata: Rp 245K)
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
                      'KELAS LAYANAN',
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                        color: AdminTheme.textMuted,
                        letterSpacing: 0.5,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      '4 Kategori Aktif',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: AdminTheme.textPrimary,
                      ),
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
                      'TARIF RATA-RATA',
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
                          'Rp 245K',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: AdminTheme.textPrimary,
                          ),
                        ),
                        SizedBox(width: 6),
                        Text(
                          '91.2% Okupansi',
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

        const SizedBox(height: 14),

        // Filter chips
        AdminFilterChips(
          options: _classFilters,
          selected: _selectedClassFilter,
          padding: EdgeInsets.zero,
          onSelected: (val) => setState(() => _selectedClassFilter = val),
        ),

        const SizedBox(height: 14),

        // Class Cards List or Empty State
        if (filtered.isEmpty)
          AdminEmptyState(
            title: 'Kelas Layanan Tidak Ditemukan',
            description:
                'Tidak ada kategori kelas layanan yang sesuai dengan filter yang dipilih.',
            onReset: () {
              setState(() {
                _selectedClassFilter = 'Semua Kelas (4)';
              });
            },
          )
        else
          ...filtered.map((c) => _buildClassCard(c)),
      ],
    );
  }

  Widget _buildClassCard(Map<String, dynamic> c) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: AdminTheme.elevatedCardDecoration,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Icon + Title + Code + Status
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AdminTheme.deepNavy,
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Icon(
                  c['icon'] as IconData,
                  color: Colors.white,
                  size: 16,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          c['name'],
                          style: const TextStyle(
                            fontSize: 13,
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
                            color: AdminTheme.deepNavy.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            c['code'],
                            style: const TextStyle(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w800,
                              color: AdminTheme.deepNavy,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      c['specs'],
                      style: const TextStyle(
                        fontSize: 10,
                        color: AdminTheme.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0x1F10B981),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'Aktif',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF10B981),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // TBB & TBA Values
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AdminTheme.background,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Batas Bawah (TBB):',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: AdminTheme.textSecondary,
                      ),
                    ),
                    Text(
                      c['tbb'],
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AdminTheme.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Batas Atas (TBA):',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: AdminTheme.textSecondary,
                      ),
                    ),
                    Text(
                      c['tba'],
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AdminTheme.textPrimary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // Tarif Efektif Saat Ini Highlight & Action Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tarif Efektif Saat Ini:',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AdminTheme.textMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    c['effectiveFare'],
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w900,
                      color: AdminTheme.orange,
                    ),
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () => _showEditFareModal(c),
                icon: const Icon(Icons.tune_rounded, size: 12),
                label: const Text(
                  'Atur Tarif',
                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminTheme.deepNavy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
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
