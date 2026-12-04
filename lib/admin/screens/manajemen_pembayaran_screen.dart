import 'package:flutter/material.dart';

import '../theme/admin_theme.dart';
import '../widgets/admin_empty_state.dart';
import '../widgets/admin_filter_chips.dart';
import '../widgets/admin_search_bar.dart';
import '../widgets/admin_status_badge.dart';

/// Screen 8: Manajemen Pembayaran (Terhubung ke tabel `public.payments` Supabase)
/// Perubahan status pembayaran langsung menyinkronkan status `public.bookings`.
class ManajemenPembayaranScreen extends StatefulWidget {
  const ManajemenPembayaranScreen({super.key});

  @override
  State<ManajemenPembayaranScreen> createState() =>
      _ManajemenPembayaranScreenState();
}

class _ManajemenPembayaranScreenState extends State<ManajemenPembayaranScreen> {
  final TextEditingController _searchCtrl = TextEditingController();

  bool _isLoading = true;
  String _selectedStatus = 'Semua';

  List<AdminPaymentItem> _payments = [];
  List<BookingTransactionItem> _bookings = [];

  static const List<String> _statusFilters = [
    'Semua',
    'Lunas',
    'Menunggu',
    'Gagal',
    'Refund',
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
      AdminService.getPayments(),
      AdminService.getBookings(),
    ]);
    if (!mounted) return;
    setState(() {
      _payments = results[0] as List<AdminPaymentItem>;
      _bookings = results[1] as List<BookingTransactionItem>;
      _isLoading = false;
    });
  }

  bool _isPaidStatus(String status) {
    final s = status.trim().toLowerCase();
    return s == 'lunas' ||
        s == 'paid' ||
        s == 'success' ||
        s == 'berhasil' ||
        s == 'sudah dibayar';
  }

  bool _isPendingStatus(String status) {
    final s = status.trim().toLowerCase();
    return s == 'menunggu' ||
        s == 'pending' ||
        s == 'menunggu pembayaran';
  }

  bool _isRefundStatus(String status) {
    final s = status.trim().toLowerCase();
    return s == 'refund' || s == 'dibatalkan';
  }

  List<AdminPaymentItem> get _filteredPayments {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _payments.where((p) {
      if (_selectedStatus != 'Semua') {
        if (_selectedStatus == 'Lunas' && !_isPaidStatus(p.status)) {
          return false;
        }
        if (_selectedStatus == 'Menunggu' && !_isPendingStatus(p.status)) {
          return false;
        }
        if (_selectedStatus == 'Refund' && !_isRefundStatus(p.status)) {
          return false;
        }
        if (_selectedStatus == 'Gagal' &&
            p.status.trim().toLowerCase() != 'gagal' &&
            p.status.trim().toLowerCase() != 'failed') {
          return false;
        }
      }

      if (q.isEmpty) return true;
      return p.paymentId.toLowerCase().contains(q) ||
          p.bookingId.toLowerCase().contains(q) ||
          p.referenceNumber.toLowerCase().contains(q) ||
          p.paymentMethod.toLowerCase().contains(q) ||
          p.paymentChannel.toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _updateStatus(AdminPaymentItem item, String newStatus) async {
    final res = await AdminService.updatePaymentStatus(
      paymentId: item.paymentId,
      newStatus: newStatus,
      bookingId: item.bookingId,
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

  Future<void> _deletePayment(AdminPaymentItem item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Catatan Pembayaran'),
        content: Text(
          'Hapus transaksi ${item.paymentId} (Booking ${item.bookingId}) dari tabel public.payments?',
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
    if (confirm != true) return;
    final res = await AdminService.deletePayment(item.paymentId);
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

  void _showStatusModal(AdminPaymentItem item) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Update Status • ${item.paymentId}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AdminTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Booking: ${item.bookingId} • Rp ${AdminTheme.formatCurrency(item.amount.toDouble())}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AdminTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              ...const ['Lunas', 'Menunggu', 'Gagal', 'Refund'].map((st) {
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.sync_alt_rounded,
                    color: AdminTheme.statusColor(st).text,
                  ),
                  title: Align(
                    alignment: Alignment.centerLeft,
                    child: AdminStatusBadge(status: st),
                  ),
                  subtitle: Text(
                    st == 'Lunas'
                        ? 'Menandai booking "${item.bookingId}" menjadi Sudah Dibayar'
                        : st == 'Refund'
                            ? 'Menandai booking "${item.bookingId}" menjadi Dibatalkan'
                            : 'Memperbarui status payment pada database',
                    style: const TextStyle(fontSize: 11),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _updateStatus(item, st);
                  },
                );
              }),
            ],
          ),
        );
      },
    );
  }

  void _showCreatePaymentModal() {
    String? selectedBookingId = _bookings.isNotEmpty
        ? (_bookings
                .where((b) => b.status == 'Menunggu Pembayaran')
                .firstOrNull
                ?.bookingId ??
            _bookings.first.bookingId)
        : null;
    final bookingCtrl = TextEditingController(text: selectedBookingId ?? '');
    final amountCtrl = TextEditingController(
      text: selectedBookingId != null
          ? _bookings
              .firstWhere((b) => b.bookingId == selectedBookingId)
              .amount
              .toString()
          : '250000',
    );
    final refCtrl = TextEditingController(
      text: 'INV-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
    );
    String method = 'QRIS';
    String channel = 'QRIS Statis / Dinamis';
    String status = 'Lunas';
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
                        const Expanded(
                          child: Text(
                            'Catat Pembayaran Baru',
                            style: TextStyle(
                              fontSize: 17,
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
                    if (_bookings.isNotEmpty) ...[
                      DropdownButtonFormField<String>(
                        initialValue: selectedBookingId,
                        isExpanded: true,
                        decoration: AdminTheme.makeInputDecoration(
                          labelText: 'Pilih Booking (public.bookings)',
                        ),
                        items: _bookings
                            .map(
                              (b) => DropdownMenuItem<String>(
                                value: b.bookingId,
                                child: Text(
                                  '${b.bookingId} • ${b.passengerName} (Rp ${AdminTheme.formatCurrency(b.amount.toDouble())})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val == null) return;
                          final found = _bookings.firstWhere(
                            (b) => b.bookingId == val,
                          );
                          setModalState(() {
                            selectedBookingId = val;
                            bookingCtrl.text = val;
                            amountCtrl.text = found.amount.toString();
                          });
                        },
                      ),
                      const SizedBox(height: 10),
                    ],
                    TextField(
                      controller: bookingCtrl,
                      decoration: AdminTheme.makeInputDecoration(
                        labelText: 'Kode Booking (booking_id)',
                        hintText: 'Contoh: TKA-123456',
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: method,
                      decoration: AdminTheme.makeInputDecoration(
                        labelText: 'Metode Pembayaran',
                      ),
                      items: const [
                        DropdownMenuItem(value: 'QRIS', child: Text('QRIS')),
                        DropdownMenuItem(
                          value: 'Virtual Account',
                          child: Text('Virtual Account'),
                        ),
                        DropdownMenuItem(
                          value: 'E-Wallet',
                          child: Text('E-Wallet'),
                        ),
                        DropdownMenuItem(
                          value: 'Saldo KAIPay',
                          child: Text('Saldo KAIPay'),
                        ),
                        DropdownMenuItem(
                          value: 'Loket Tunai',
                          child: Text('Loket Tunai'),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          setModalState(() {
                            method = v;
                            channel = v == 'Virtual Account'
                                ? 'BCA Virtual Account'
                                : v == 'E-Wallet'
                                    ? 'GoPay / OVO / DANA'
                                    : v;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: refCtrl,
                      decoration: AdminTheme.makeInputDecoration(
                        labelText: 'Nomor Referensi / Invoice',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: amountCtrl,
                            keyboardType: TextInputType.number,
                            decoration: AdminTheme.makeInputDecoration(
                              labelText: 'Nominal (Rp)',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: status,
                            decoration: AdminTheme.makeInputDecoration(
                              labelText: 'Status',
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'Lunas',
                                child: Text('Lunas'),
                              ),
                              DropdownMenuItem(
                                value: 'Menunggu',
                                child: Text('Menunggu'),
                              ),
                            ],
                            onChanged: (v) {
                              if (v != null) setModalState(() => status = v);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: AdminTheme.primaryButton,
                        onPressed: saving
                            ? null
                            : () async {
                                final bId = bookingCtrl.text.trim();
                                final amt =
                                    int.tryParse(amountCtrl.text.trim()) ?? 0;
                                if (bId.isEmpty || amt <= 0) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Kode booking dan nominal valid wajib diisi.',
                                      ),
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                  return;
                                }
                                setModalState(() => saving = true);
                                final res =
                                    await AdminService.createManualPayment(
                                  bookingId: bId,
                                  paymentMethod: method,
                                  paymentChannel: channel,
                                  referenceNumber: refCtrl.text.trim(),
                                  amount: amt,
                                  status: status,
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
                          saving ? 'Menyimpan...' : 'Simpan ke public.payments',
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

  Map<String, int> _computeChannelBreakdown() {
    final counts = <String, int>{};
    for (final p in _payments) {
      final raw = '${p.paymentMethod} ${p.paymentChannel}'.toLowerCase();
      String key = 'Lainnya';
      if (raw.contains('qris')) {
        key = 'QRIS';
      } else if (raw.contains('va') || raw.contains('virtual')) {
        key = 'Virtual Account';
      } else if (raw.contains('kaipay') || raw.contains('saldo')) {
        key = 'Saldo KAIPay';
      } else if (raw.contains('gopay') ||
          raw.contains('ovo') ||
          raw.contains('dana') ||
          raw.contains('wallet')) {
        key = 'E-Wallet';
      }
      counts[key] = (counts[key] ?? 0) + 1;
    }
    return counts;
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredPayments;
    final paidSum = _payments
        .where((p) => _isPaidStatus(p.status))
        .fold<int>(0, (s, p) => s + p.amount);
    final pendingCount =
        _payments.where((p) => _isPendingStatus(p.status)).length;
    final refundCount =
        _payments.where((p) => _isRefundStatus(p.status)).length;
    final channels = _computeChannelBreakdown();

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
                    Text('Manajemen Pembayaran', style: AdminTheme.headingL),
                    SizedBox(height: 4),
                    Text(
                      'Mutasi real tabel public.payments (sinkron otomatis dengan status booking User)',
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
                onPressed: _showCreatePaymentModal,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Catat Bayar'),
              ),
            ],
          ),
          const SizedBox(height: 16),

          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildKpi(
                  'Pemasukan Lunas',
                  'Rp ${AdminTheme.formatCompactCurrency(paidSum.toDouble())}',
                  AdminTheme.success,
                ),
                const SizedBox(width: 10),
                _buildKpi(
                  'Total Transaksi',
                  '${_payments.length}',
                  AdminTheme.deepNavy,
                ),
                const SizedBox(width: 10),
                _buildKpi(
                  'Menunggu',
                  '$pendingCount',
                  AdminTheme.warning,
                ),
                const SizedBox(width: 10),
                _buildKpi(
                  'Refund / Batal',
                  '$refundCount',
                  AdminTheme.error,
                ),
              ],
            ),
          ),

          if (channels.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: AdminTheme.elevatedCardDecoration,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Komposisi Channel Gateway (Live)',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AdminTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...channels.entries.map((e) {
                    final pct = _payments.isEmpty
                        ? 0.0
                        : (e.value / _payments.length).clamp(0.0, 1.0);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                e.key,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AdminTheme.textSecondary,
                                ),
                              ),
                              Text(
                                '${e.value} trx (${(pct * 100).toStringAsFixed(0)}%)',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AdminTheme.deepNavy,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: pct,
                              minHeight: 6,
                              backgroundColor: AdminTheme.border,
                              color: AdminTheme.orange,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),

          AdminSearchBar(
            controller: _searchCtrl,
            hintText: 'Cari ID payment, booking ID, referensi, atau metode...',
            padding: EdgeInsets.zero,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),

          AdminFilterChips(
            options: _statusFilters,
            selected: _selectedStatus,
            padding: EdgeInsets.zero,
            onSelected: (v) => setState(() => _selectedStatus = v),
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
              title: 'Tidak Ada Data Pembayaran',
              description:
                  'Belum ada catatan pada tabel public.payments yang sesuai filter.',
              onReset: () {
                _searchCtrl.clear();
                setState(() => _selectedStatus = 'Semua');
              },
            )
          else
            ...filtered.map(_buildPaymentCard),
        ],
      ),
    );
  }

  Widget _buildKpi(String title, String value, Color accent) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: AdminTheme.elevatedCardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AdminTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentCard(AdminPaymentItem item) {
    final formattedDate = AdminTheme.formatDateTime(item.createdAt);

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
                child: Text(
                  item.paymentId,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AdminTheme.deepNavy,
                  ),
                ),
              ),
              AdminStatusBadge(status: item.status),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Booking: ${item.bookingId}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AdminTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${item.paymentMethod} • ${item.paymentChannel}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AdminTheme.textSecondary,
                      ),
                    ),
                    if (item.referenceNumber.isNotEmpty)
                      Text(
                        'Ref: ${item.referenceNumber}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AdminTheme.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
              Text(
                'Rp ${AdminTheme.formatCurrency(item.amount.toDouble())}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AdminTheme.deepNavy,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  formattedDate,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AdminTheme.textMuted,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => _showStatusModal(item),
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('Ubah Status'),
              ),
              IconButton(
                tooltip: 'Hapus Pembayaran',
                onPressed: () => _deletePayment(item),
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
