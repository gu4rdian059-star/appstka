import 'package:flutter/material.dart';
import '../theme/admin_theme.dart';
import '../widgets/admin_search_bar.dart';
import '../widgets/admin_filter_chips.dart';
import '../widgets/admin_status_badge.dart';
import '../widgets/admin_empty_state.dart';

/// Screen 8: Manajemen Pembayaran (Arus Kas, Settlement Gateway & Rekonsiliasi)
class ManajemenPembayaranScreen extends StatefulWidget {
  const ManajemenPembayaranScreen({super.key});

  @override
  State<ManajemenPembayaranScreen> createState() =>
      _ManajemenPembayaranScreenState();
}

class _ManajemenPembayaranScreenState extends State<ManajemenPembayaranScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedFilter = 'Semua (1.566)';

  final List<String> _filters = [
    'Semua (1.566)',
    'Berhasil (1.492)',
    'Menunggu (42)',
    'Gagal/Batal (24)',
    'Refund (8)',
  ];

  final List<Map<String, dynamic>> _transactions = [
    {
      'txId': 'TKA-20261024-8891',
      'channel': 'PT O PERSERO',
      'status': 'Berhasil',
      'pnr': 'TKA-299102',
      'trainName': 'KA Argo Bromo Anggrek',
      'passengerName': "Muhammad Syafi'i Maulana",
      'seat': 'Eks 1/11D',
      'amount': 'Rp 580.000',
      'method': 'Mandiri VA',
      'ref': 'VA-102948',
      'time': '14:20 WIB',
      'filterCategory': 'Berhasil (1.492)',
      'isRefund': false,
    },
    {
      'txId': 'TKA-20261024-8892',
      'channel': 'QRIS DINAMIS',
      'status': 'Menunggu Bayar',
      'pnr': 'TKA-772818',
      'trainName': 'KA Taksaka Pagi',
      'passengerName': 'Siti Rahmawati',
      'seat': 'Eks 2/5A',
      'amount': 'Rp 740.000',
      'method': 'QRIS BRI',
      'ref': 'QRIS-99214',
      'time': '14:15 WIB',
      'filterCategory': 'Menunggu (42)',
      'isRefund': false,
    },
    {
      'txId': 'TKA-20261024-8712',
      'channel': 'TRANSFER REFUND',
      'status': 'Refund Selesai',
      'pnr': 'TKA-620102',
      'trainName': 'KA Mutiara Timur',
      'passengerName': 'Hendra Gunawan',
      'seat': 'Bis 2/6A',
      'amount': '- Rp 280.000',
      'admFee': 'Rp 20.000',
      'originAmount': 'Rp 300.000',
      'method': 'BCA Refund',
      'ref': 'REF-38291',
      'time': '12:40 WIB',
      'filterCategory': 'Refund (8)',
      'isRefund': true,
    },
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _exportReport() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(22),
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
            const Text(
              'Export Laporan Transaksi & Settlement',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: AdminTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Pilih format file laporan rekonsiliasi keuangan yang ingin diunduh:',
              style: TextStyle(fontSize: 11, color: AdminTheme.textSecondary),
            ),
            const SizedBox(height: 14),
            _buildExportOption(
              ctx,
              icon: Icons.table_chart_rounded,
              title: 'Laporan Rekonsiliasi Gateway (Excel .xlsx)',
              subtitle: 'Data detail 1.566 mutasi transaksi & fee PGW',
            ),
            _buildExportOption(
              ctx,
              icon: Icons.picture_as_pdf_rounded,
              title: 'Ringkasan Eksekutif Keuangan (PDF)',
              subtitle: 'Rekapitulasi GMV Rp 412.85 Jt & grafik tren harian',
            ),
            _buildExportOption(
              ctx,
              icon: Icons.insert_drive_file_rounded,
              title: 'Raw Audit Log Transaksi (CSV)',
              subtitle: 'Log teknis settlement untuk integrasi SAP / ERP',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExportOption(
    BuildContext ctx, {
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AdminTheme.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AdminTheme.border),
      ),
      child: ListTile(
        dense: true,
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AdminTheme.deepNavy.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: AdminTheme.deepNavy, size: 18),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: AdminTheme.textPrimary,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(fontSize: 10, color: AdminTheme.textSecondary),
        ),
        trailing: const Icon(Icons.download_rounded, size: 18, color: AdminTheme.orange),
        onTap: () {
          Navigator.pop(ctx);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$title berhasil diekspor dan diunduh.'),
              backgroundColor: AdminTheme.deepNavy,
              behavior: SnackBarBehavior.floating,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchCtrl.text.toLowerCase();
    final filtered = _transactions.where((t) {
      final matchesSearch = t['txId'].toString().toLowerCase().contains(query) ||
          t['pnr'].toString().toLowerCase().contains(query) ||
          t['passengerName'].toString().toLowerCase().contains(query) ||
          t['ref'].toString().toLowerCase().contains(query);
      if (!matchesSearch) return false;
      if (_selectedFilter.startsWith('Semua')) return true;
      return t['filterCategory'] == _selectedFilter;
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
                  'ARUS KAS & SETTLEMENT KEUANGAN — REAL TIME',
                  style: TextStyle(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w800,
                    color: AdminTheme.textSecondary,
                    letterSpacing: 0.6,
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

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Manajemen Pembayaran',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: AdminTheme.textPrimary,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Area Transaksi, Settlement Gateway & Rekonsiliasi',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: AdminTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            ElevatedButton.icon(
              onPressed: _exportReport,
              icon: const Icon(Icons.download_rounded, size: 14),
              label: const Text(
                'Export',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AdminTheme.orange,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
            ),
          ],
        ),

        const SizedBox(height: 14),

        // Deep Navy Financial Hero Card
        _buildFinancialHeroCard(),

        const SizedBox(height: 12),

        // Search Bar
        AdminSearchBar(
          controller: _searchCtrl,
          hintText: 'Cari kode transaksi, PNR, nama pemesan...',
          padding: EdgeInsets.zero,
          onChanged: (_) => setState(() {}),
        ),

        const SizedBox(height: 10),

        // Filter Pills
        AdminFilterChips(
          options: _filters,
          selected: _selectedFilter,
          padding: EdgeInsets.zero,
          onSelected: (val) => setState(() => _selectedFilter = val),
        ),

        const SizedBox(height: 14),

        // Transaction Cards List or Empty State
        if (filtered.isEmpty)
          AdminEmptyState(
            title: 'Transaksi Tidak Ditemukan',
            description:
                'Tidak ada data transaksi pembayaran yang sesuai dengan kata kunci "${_searchCtrl.text}" atau filter yang dipilih.',
            onReset: () {
              setState(() {
                _searchCtrl.clear();
                _selectedFilter = 'Semua (1.566)';
              });
            },
          )
        else
          ...filtered.map((tx) => _buildTransactionCard(tx)),
      ],
    );
  }

  Widget _buildFinancialHeroCard() {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF031330),
            Color(0xFF062056),
            Color(0xFF0A2E78),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x28062056),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'TOTAL TRANSAKSI HARI INI',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF94A3B8),
                      letterSpacing: 0.6,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Rp 412.850.000',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: -0.5,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  '+8.7% vs target',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF10B981),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Two Sub Metric Columns
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'VOLUME',
                        style: TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        '1.566 Mutasi',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        '+99.6% Sukses',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF10B981),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'REFUND',
                        style: TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Rp 14.200.000',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        '8 Disetujui',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFEF4444),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Komposisi Kanal Gateway
          const Text(
            'KOMPOSISI KANAL GATEWAY',
            style: TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF94A3B8),
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                flex: 45,
                child: Container(
                  height: 6,
                  decoration: const BoxDecoration(
                    color: AdminTheme.orange,
                    borderRadius: BorderRadius.horizontal(left: Radius.circular(3)),
                  ),
                ),
              ),
              const SizedBox(width: 2),
              Expanded(
                flex: 38,
                child: Container(
                  height: 6,
                  color: const Color(0xFF38BDF8),
                ),
              ),
              const SizedBox(width: 2),
              Expanded(
                flex: 17,
                child: Container(
                  height: 6,
                  decoration: const BoxDecoration(
                    color: Color(0xFF10B981),
                    borderRadius: BorderRadius.horizontal(right: Radius.circular(3)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('QRIS (45%)', style: TextStyle(fontSize: 9, color: Colors.white70)),
              Text('VA Bank (38%)', style: TextStyle(fontSize: 9, color: Colors.white70)),
              Text('E-Wallet (17%)', style: TextStyle(fontSize: 9, color: Colors.white70)),
            ],
          ),

          const SizedBox(height: 12),

          // Status Payment Gateway (PGW)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.shield_outlined, size: 13, color: Color(0xFF10B981)),
                    SizedBox(width: 6),
                    Text(
                      'Status Gateway: Midtrans, Xendit & BRI Direct',
                      style: TextStyle(fontSize: 9.5, color: Colors.white),
                    ),
                  ],
                ),
                Text(
                  '123 ms (100% UP)',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF10B981),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionCard(Map<String, dynamic> tx) {
    final bool isRefund = tx['isRefund'] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: AdminTheme.elevatedCardDecoration,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: TxId + Status
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tx['txId'],
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: AdminTheme.deepNavy,
                    ),
                  ),
                  Text(
                    tx['channel'],
                    style: const TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: AdminTheme.textMuted,
                    ),
                  ),
                ],
              ),
              AdminStatusBadge(status: tx['status']),
            ],
          ),

          const SizedBox(height: 8),

          // Details box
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
                    Text(
                      'PNR: ${tx['pnr']}',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: AdminTheme.textPrimary,
                      ),
                    ),
                    Text(
                      tx['trainName'],
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AdminTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Penumpang: ${tx['passengerName']}',
                      style: const TextStyle(
                        fontSize: 10,
                        color: AdminTheme.textSecondary,
                      ),
                    ),
                    Text(
                      'Kursi: ${tx['seat']}',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AdminTheme.deepNavy,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // Nominal & Payment method
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isRefund ? 'NOMINAL REFUND' : 'NOMINAL SALDO',
                    style: const TextStyle(
                      fontSize: 8.5,
                      fontWeight: FontWeight.w700,
                      color: AdminTheme.textMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    tx['amount'],
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: isRefund
                          ? const Color(0xFFEF4444)
                          : AdminTheme.textPrimary,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'METODE: ${tx['method']}',
                    style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: AdminTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    'REF: ${tx['ref']}',
                    style: const TextStyle(
                      fontSize: 9,
                      color: AdminTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Action Buttons
          if (isRefund)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Bukti transfer refund bank (${tx['ref']}) termuat'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                icon: const Icon(Icons.receipt_long_outlined, size: 14),
                label: const Text(
                  'Lihat Bukti Transfer Refund Bank',
                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  side: const BorderSide(color: AdminTheme.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            )
          else if (tx['status'] == 'Menunggu Bayar')
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Status gateway: Pending di server bank'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      side: const BorderSide(color: AdminTheme.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Cek Status Gateway',
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Manual re-check gateway berhasil disinkronkan'),
                          backgroundColor: AdminTheme.deepNavy,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AdminTheme.deepNavy,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Manual Re-Check',
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            )
          else
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Bukti bayar ${tx['txId']} berhasil diunduh'),
                      backgroundColor: AdminTheme.deepNavy,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                icon: const Icon(Icons.download_rounded, size: 14),
                label: const Text(
                  'Unduh Bukti Bayar',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminTheme.deepNavy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
