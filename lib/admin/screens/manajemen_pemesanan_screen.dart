import 'package:flutter/material.dart';
import '../theme/admin_theme.dart';
import '../widgets/admin_search_bar.dart';
import '../widgets/admin_filter_chips.dart';
import '../widgets/admin_status_badge.dart';
import '../widgets/admin_empty_state.dart';

/// Screen 7: Manajemen Pemesanan (Monitoring Tiket & Reservasi)
class ManajemenPemesananScreen extends StatefulWidget {
  const ManajemenPemesananScreen({super.key});

  @override
  State<ManajemenPemesananScreen> createState() =>
      _ManajemenPemesananScreenState();
}

class _ManajemenPemesananScreenState extends State<ManajemenPemesananScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedStatus = 'Semua (1.482)';
  final Set<String> _unmaskedPnrs = {};

  String _maskNik(String rawNik, bool isUnmasked) {
    if (isUnmasked) return rawNik;
    final parts = rawNik.split('-');
    if (parts.length >= 3) {
      final last = parts.last;
      return '${parts.first}-***-**${last.length >= 2 ? last.substring(last.length - 2) : last}';
    }
    if (rawNik.length > 6) {
      return '${rawNik.substring(0, 3)}******${rawNik.substring(rawNik.length - 2)}';
    }
    return '***-***-****';
  }

  final List<String> _filters = [
    'Semua (1.482)',
    'Terbit (1.340)',
    'Menunggu Bayar (92)',
    'Batal/Refund (50)',
  ];

  final List<Map<String, dynamic>> _bookings = [
    {
      'pnr': 'TKA-881816',
      'paymentChannel': 'QRIS-BRI',
      'status': 'Terbit / Selesai',
      'passengerName': "Muhammad Safi'i Maulana",
      'passengerType': 'Dewasa | Pria',
      'nik': '317-102-1201',
      'seat': 'EKS 1 / 11D',
      'trainName': 'KA 2 Argo Bromo Anggrek',
      'wagonClass': 'EKSEKUTIF SS',
      'origin': 'GMR (08:20)',
      'dest': 'SBI (16:35)',
      'date': '24 Nov 2026',
      'total': 'Rp 580.000',
      'paymentStatus': 'Lunas',
      'filterCategory': 'Terbit (1.340)',
    },
    {
      'pnr': 'TKA-772818',
      'paymentChannel': 'Mandiri VA',
      'status': 'Menunggu Bayar',
      'passengerName': 'Siti Rahmawati',
      'passengerType': '1 Dewasa, 1 Bayi',
      'nik': '327-109-8812',
      'seat': 'EKS 2 / 5A, 5B',
      'trainName': 'KA 67 Taksaka Pagi',
      'wagonClass': 'EKSEKUTIF',
      'origin': 'GMR (09:10)',
      'dest': 'YK (15:25)',
      'date': '24 Nov 2026',
      'total': 'Rp 740.000',
      'paymentStatus': 'Menunggu',
      'filterCategory': 'Menunggu Bayar (92)',
    },
    {
      'pnr': 'TKA-682810',
      'paymentChannel': 'BCA KlikPay',
      'status': 'Refund Selesai',
      'passengerName': 'Hendra Gunawan',
      'passengerType': '1 Dewasa',
      'nik': '357-810-9112',
      'seat': 'BIS 2 / 6A',
      'trainName': 'KA 205A Mutiara Timur',
      'wagonClass': 'BISNIS',
      'origin': 'SGU (15:30)',
      'dest': 'KTG (21:45)',
      'date': '24 Nov 2026',
      'total': 'Rp 310.000',
      'paymentStatus': 'Refund Sukses',
      'filterCategory': 'Batal/Refund (50)',
    },
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showBookingDetailModal(Map<String, dynamic> b) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Detail Pemesanan Tiket',
                      style: AdminTheme.headingL,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Kode PNR: ${b['pnr']}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AdminTheme.deepNavy,
                      ),
                    ),
                  ],
                ),
                AdminStatusBadge(status: b['status']),
              ],
            ),
            const SizedBox(height: 16),

            // Passenger Info
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AdminTheme.background,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: [
                  _buildDetailRow('Nama Penumpang', b['passengerName']),
                  const SizedBox(height: 6),
                  _buildDetailRow('Tipe / NIK', '${b['passengerType']} • ${b['nik']}'),
                  const SizedBox(height: 6),
                  _buildDetailRow('Nomor Kursi', b['seat']),
                  const SizedBox(height: 6),
                  _buildDetailRow('Layanan Kereta', b['trainName']),
                  const SizedBox(height: 6),
                  _buildDetailRow('Rute & Relasi', '${b['origin']} → ${b['dest']}'),
                  const SizedBox(height: 6),
                  _buildDetailRow('Metode Pembayaran', b['paymentChannel']),
                  const SizedBox(height: 6),
                  _buildDetailRow('Total Transaksi', b['total'], isBold: true),
                ],
              ),
            ),

            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: AdminTheme.outlinedButton,
                    child: const Text('Tutup'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('E-Boarding Pass ${b['pnr']} berhasil di-verifikasi'),
                          backgroundColor: AdminTheme.deepNavy,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    icon: const Icon(Icons.qr_code_2_rounded, size: 16),
                    label: const Text('Boarding Pass'),
                    style: AdminTheme.primaryButton,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AdminTheme.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: isBold ? FontWeight.w900 : FontWeight.w700,
            color: isBold ? AdminTheme.deepNavy : AdminTheme.textPrimary,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchCtrl.text.toLowerCase();
    final filtered = _bookings.where((b) {
      final matchesSearch = b['pnr'].toString().toLowerCase().contains(query) ||
          b['passengerName'].toString().toLowerCase().contains(query) ||
          b['trainName'].toString().toLowerCase().contains(query);
      if (!matchesSearch) return false;
      if (_selectedStatus.startsWith('Semua')) return true;
      return b['filterCategory'] == _selectedStatus;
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
                  'MONITORING TIKET',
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
              '24 Nov 2026',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AdminTheme.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        const Text(
          'Manajemen Pemesanan',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: AdminTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        const Text(
          'Monitoring Reservasi, Status Tiket & Manifest KA',
          style: TextStyle(
            fontSize: 10.5,
            color: AdminTheme.textSecondary,
          ),
        ),

        const SizedBox(height: 12),

        // 2 KPI Boxes (Total Booking Hari Ini: 1.482, Status Tiket Aktif: 1.340)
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
                      'TOTAL BOOKING HARI INI',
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
                          '1.482',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: AdminTheme.textPrimary,
                          ),
                        ),
                        SizedBox(width: 6),
                        Text(
                          '+12.4% vs Kemarin',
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
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: AdminTheme.elevatedCardDecoration,
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'STATUS TIKET AKTIF',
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
                          '1.340',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: AdminTheme.textPrimary,
                          ),
                        ),
                        SizedBox(width: 6),
                        Text(
                          '98.4% Okupansi',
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

        const SizedBox(height: 12),

        // Search Bar
        AdminSearchBar(
          controller: _searchCtrl,
          hintText: 'Cari Kode PNR, Nama Penumpang, No. KA...',
          padding: EdgeInsets.zero,
          onChanged: (_) => setState(() {}),
        ),

        const SizedBox(height: 10),

        // Filter Pills
        AdminFilterChips(
          options: _filters,
          selected: _selectedStatus,
          padding: EdgeInsets.zero,
          onSelected: (val) => setState(() => _selectedStatus = val),
        ),

        const SizedBox(height: 14),

        // Booking Cards List or Empty State
        if (filtered.isEmpty)
          AdminEmptyState(
            title: 'Pemesanan Tidak Ditemukan',
            description:
                'Tidak ada data booking atau reservasi yang cocok dengan kata kunci "${_searchCtrl.text}" atau filter yang dipilih.',
            onReset: () {
              setState(() {
                _searchCtrl.clear();
                _selectedStatus = 'Semua (1.482)';
              });
            },
          )
        else
          ...filtered.map((b) => _buildBookingCard(b)),
      ],
    );
  }

  Widget _buildBookingCard(Map<String, dynamic> b) {
    final bool isUnmasked = _unmaskedPnrs.contains(b['pnr']);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: AdminTheme.elevatedCardDecoration,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: PNR + Channel + Status Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    b['pnr'],
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: AdminTheme.deepNavy,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: AdminTheme.background,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: AdminTheme.border),
                    ),
                    child: Text(
                      b['paymentChannel'],
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: AdminTheme.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              AdminStatusBadge(status: b['status']),
            ],
          ),

          const SizedBox(height: 8),

          // Passenger info & Seat
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      b['passengerName'],
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: AdminTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(
                          '${b['passengerType']} • NIK: ${_maskNik(b['nik'], isUnmasked)}',
                          style: const TextStyle(
                            fontSize: 10,
                            color: AdminTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        InkWell(
                          onTap: () {
                            setState(() {
                              if (isUnmasked) {
                                _unmaskedPnrs.remove(b['pnr']);
                              } else {
                                _unmaskedPnrs.add(b['pnr']);
                              }
                            });
                          },
                          child: Icon(
                            isUnmasked
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 13,
                            color: AdminTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AdminTheme.background,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'KURSI',
                      style: TextStyle(
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                        color: AdminTheme.textMuted,
                      ),
                    ),
                    Text(
                      b['seat'],
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AdminTheme.deepNavy,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Train info & Route
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AdminTheme.background,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        b['trainName'],
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: AdminTheme.textPrimary,
                        ),
                      ),
                      Text(
                        '${b['wagonClass']} • ${b['origin']} → ${b['dest']}',
                        style: const TextStyle(
                          fontSize: 9.5,
                          color: AdminTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  b['date'],
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: AdminTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // Footer: Total & Actions
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'TOTAL TRANSAKSI',
                    style: TextStyle(
                      fontSize: 8.5,
                      fontWeight: FontWeight.w700,
                      color: AdminTheme.textMuted,
                    ),
                  ),
                  Text(
                    b['total'],
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: AdminTheme.textPrimary,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  OutlinedButton(
                    onPressed: () => _showBookingDetailModal(b),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      side: const BorderSide(color: AdminTheme.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text(
                      'Detail',
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 6),
                  ElevatedButton(
                    onPressed: () => _showBookingDetailModal(b),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AdminTheme.deepNavy,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      visualDensity: VisualDensity.compact,
                      elevation: 0,
                    ),
                    child: const Text(
                      'Boarding Pass',
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800),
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
