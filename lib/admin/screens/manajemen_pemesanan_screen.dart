import 'package:flutter/material.dart';

import '../theme/admin_theme.dart';
import '../widgets/admin_empty_state.dart';
import '../widgets/admin_filter_chips.dart';
import '../widgets/admin_search_bar.dart';
import '../widgets/admin_status_badge.dart';

/// Screen 7: Manajemen Pemesanan (Terhubung ke tabel `public.bookings` & `public.cancellations` Supabase)
/// Status & alur pemesanan diselaraskan penuh dengan menu Pesanan, Tiket Saya, dan Refund User.
class ManajemenPemesananScreen extends StatefulWidget {
  const ManajemenPemesananScreen({super.key});

  @override
  State<ManajemenPemesananScreen> createState() =>
      _ManajemenPemesananScreenState();
}

class _ManajemenPemesananScreenState extends State<ManajemenPemesananScreen> {
  final TextEditingController _searchCtrl = TextEditingController();

  bool _isLoading = true;
  String _selectedStatus = 'Semua';

  List<BookingTransactionItem> _bookings = [];
  List<TrainScheduleItem> _schedules = [];

  static const List<String> _statusFilters = [
    'Semua',
    'Menunggu Pembayaran',
    'Sudah Dibayar',
    'Perjalanan Selesai',
    'Dibatalkan',
    'Kedaluwarsa',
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
      AdminService.getBookings(),
      AdminService.getTrainSchedules(),
    ]);
    if (!mounted) return;
    setState(() {
      _bookings = results[0] as List<BookingTransactionItem>;
      _schedules = results[1] as List<TrainScheduleItem>;
      _isLoading = false;
    });
  }

  List<BookingTransactionItem> get _filteredBookings {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _bookings.where((b) {
      if (_selectedStatus != 'Semua' && b.status != _selectedStatus) {
        return false;
      }
      if (q.isEmpty) return true;
      return b.bookingId.toLowerCase().contains(q) ||
          b.passengerName.toLowerCase().contains(q) ||
          b.passengerEmail.toLowerCase().contains(q) ||
          b.trainName.toLowerCase().contains(q) ||
          b.trainNumber.toLowerCase().contains(q) ||
          b.route.toLowerCase().contains(q) ||
          b.seatNumber.toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _updateStatus(
    BookingTransactionItem item,
    String newStatus, {
    String? cancelReason,
    int? refundAmount,
  }) async {
    final res = await AdminService.updateBookingStatus(
      bookingId: item.bookingId,
      newStatus: newStatus,
      cancelReason: cancelReason,
      refundAmount: refundAmount,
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

  Future<void> _deleteBooking(BookingTransactionItem item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Data Pemesanan'),
        content: Text(
          'Hapus pemesanan ${item.bookingId} atas nama ${item.passengerName} dari tabel public.bookings?',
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
    final res = await AdminService.deleteBooking(bookingId: item.bookingId);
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

  void _showBookingDetailModal(BookingTransactionItem item) {
    String chosenStatus = item.status;
    final reasonCtrl = TextEditingController(text: item.cancelReason ?? '');
    final defaultRefund = (item.refundAmount ?? 0) > 0
        ? item.refundAmount!
        : (item.amount * 0.75).round();
    final refundCtrl = TextEditingController(text: defaultRefund.toString());
    bool updating = false;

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
                                'Kode Booking ${item.bookingId}',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: AdminTheme.deepNavy,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${item.trainName} (${item.trainNumber})',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AdminTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        AdminStatusBadge(status: item.status),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AdminTheme.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AdminTheme.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _detailRow('Penumpang', item.passengerName),
                          _detailRow('NIK', item.passengerNik),
                          _detailRow('Email', item.passengerEmail),
                          _detailRow('No. HP', item.passengerPhone),
                          const Divider(height: 16),
                          _detailRow('Rute', item.route),
                          _detailRow(
                            'Tanggal & Jam',
                            '${item.travelDate} • ${item.departureTime} - ${item.arrivalTime}',
                          ),
                          _detailRow(
                            'Kelas & Kursi',
                            '${item.wagonClass} • Kursi ${item.seatNumber}',
                          ),
                          _detailRow(
                            'Pembayaran',
                            '${item.paymentMethod}${item.vaNumber.isNotEmpty ? ' (${item.vaNumber})' : ''}',
                          ),
                          _detailRow(
                            'Total Bayar',
                            'Rp ${AdminTheme.formatCurrency(item.amount.toDouble())}',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: _statusFilters.contains(chosenStatus) &&
                              chosenStatus != 'Semua'
                          ? chosenStatus
                          : 'Menunggu Pembayaran',
                      decoration: AdminTheme.makeInputDecoration(
                        labelText: 'Ubah Status Pemesanan',
                      ),
                      items: _statusFilters
                          .where((s) => s != 'Semua')
                          .map(
                            (s) => DropdownMenuItem(value: s, child: Text(s)),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => chosenStatus = val);
                        }
                      },
                    ),
                    if (chosenStatus == 'Dibatalkan') ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: reasonCtrl,
                        decoration: AdminTheme.makeInputDecoration(
                          labelText: 'Alasan Pembatalan',
                          hintText: 'Contoh: Permintaan penumpang / refund loket',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: refundCtrl,
                        keyboardType: TextInputType.number,
                        decoration: AdminTheme.makeInputDecoration(
                          labelText: 'Nominal Refund (Rp)',
                          hintText: 'Contoh: 187500',
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        if (item.status == 'Sudah Dibayar')
                          Expanded(
                            child: OutlinedButton.icon(
                              style: AdminTheme.outlinedButton,
                              onPressed: updating
                                  ? null
                                  : () async {
                                      setModalState(() => updating = true);
                                      final res = await AdminService
                                          .verifyAndCompleteBoarding(
                                        item.bookingId,
                                      );
                                      if (!ctx.mounted) return;
                                      setModalState(() => updating = false);
                                      Navigator.pop(ctx);
                                      if (mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(res.message),
                                            backgroundColor: res.success
                                                ? AdminTheme.success
                                                : AdminTheme.error,
                                            behavior: SnackBarBehavior.floating,
                                          ),
                                        );
                                        if (res.success) await _loadData();
                                      }
                                    },
                              icon: const Icon(Icons.qr_code_scanner, size: 16),
                              label: const Text('Selesai Boarding'),
                            ),
                          ),
                        if (item.status == 'Sudah Dibayar')
                          const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            style: AdminTheme.primaryButton,
                            onPressed: updating
                                ? null
                                : () async {
                                    setModalState(() => updating = true);
                                    Navigator.pop(ctx);
                                    await _updateStatus(
                                      item,
                                      chosenStatus,
                                      cancelReason:
                                          chosenStatus == 'Dibatalkan'
                                              ? reasonCtrl.text.trim()
                                              : null,
                                      refundAmount: chosenStatus == 'Dibatalkan'
                                          ? int.tryParse(refundCtrl.text.trim())
                                          : null,
                                    );
                                  },
                            child: Text(
                              updating ? 'Menyimpan...' : 'Simpan Status',
                            ),
                          ),
                        ),
                      ],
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

  void _showCreateManualBookingModal() {
    if (_schedules.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Buat jadwal perjalanan terlebih dahulu agar pesanan dapat dipilih dari jadwal aktif.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    TrainScheduleItem selectedSchedule = _schedules.first;
    String selectedClass = selectedSchedule.availableClasses.isNotEmpty
        ? selectedSchedule.availableClasses.first
        : 'Eksekutif';
    String selectedStatus = 'Sudah Dibayar';
    String paymentMethod = 'Loket Tunai';

    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController(text: '0812');
    final nikCtrl = TextEditingController();
    final seatCtrl = TextEditingController(text: '1A');
    final dateCtrl = TextEditingController(
      text: DateTime.now().toIso8601String().split('T').first,
    );
    final amountCtrl = TextEditingController(
      text: selectedSchedule.fare.toString(),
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
                        const Expanded(
                          child: Text(
                            'Input Pemesanan Manual (Loket / POS)',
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
                    DropdownButtonFormField<String>(
                      initialValue: selectedSchedule.id,
                      isExpanded: true,
                      decoration: AdminTheme.makeInputDecoration(
                        labelText: 'Jadwal Kereta (public.train_schedules)',
                      ),
                      items: _schedules
                          .map(
                            (s) => DropdownMenuItem<String>(
                              value: s.id,
                              child: Text(
                                '${s.trainName} (${s.originCode}→${s.destCode} ${s.departureTime})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val == null) return;
                        final found = _schedules.firstWhere((s) => s.id == val);
                        setModalState(() {
                          selectedSchedule = found;
                          selectedClass = found.availableClasses.isNotEmpty
                              ? found.availableClasses.first
                              : 'Eksekutif';
                          amountCtrl.text = found.fare.toString();
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: nameCtrl,
                      decoration: AdminTheme.makeInputDecoration(
                        labelText: 'Nama Penumpang',
                        hintText: 'Sesuai KTP / Paspor',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: nikCtrl,
                            keyboardType: TextInputType.number,
                            decoration: AdminTheme.makeInputDecoration(
                              labelText: 'NIK Penumpang',
                              hintText: '16 digit NIK',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: phoneCtrl,
                            keyboardType: TextInputType.phone,
                            decoration: AdminTheme.makeInputDecoration(
                              labelText: 'No. HP',
                              hintText: '0812xxx',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: AdminTheme.makeInputDecoration(
                        labelText: 'Email Penumpang (opsional)',
                        hintText: 'penumpang@email.com',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: selectedSchedule.availableClasses
                                    .contains(selectedClass)
                                ? selectedClass
                                : selectedSchedule.availableClasses.firstOrNull ??
                                    'Eksekutif',
                            decoration: AdminTheme.makeInputDecoration(
                              labelText: 'Kelas',
                            ),
                            items: (selectedSchedule.availableClasses.isNotEmpty
                                    ? selectedSchedule.availableClasses
                                    : ['Eksekutif', 'Bisnis', 'Ekonomi'])
                                .map(
                                  (c) => DropdownMenuItem(
                                    value: c,
                                    child: Text(c),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setModalState(() => selectedClass = v);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: seatCtrl,
                            decoration: AdminTheme.makeInputDecoration(
                              labelText: 'Nomor Kursi',
                              hintText: '1A',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: dateCtrl,
                            decoration: AdminTheme.makeInputDecoration(
                              labelText: 'Tanggal Berangkat',
                              hintText: 'YYYY-MM-DD',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: amountCtrl,
                            keyboardType: TextInputType.number,
                            decoration: AdminTheme.makeInputDecoration(
                              labelText: 'Total Tagihan (Rp)',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: paymentMethod,
                            decoration: AdminTheme.makeInputDecoration(
                              labelText: 'Metode Bayar',
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'Loket Tunai',
                                child: Text('Loket Tunai'),
                              ),
                              DropdownMenuItem(
                                value: 'QRIS',
                                child: Text('QRIS'),
                              ),
                              DropdownMenuItem(
                                value: 'Virtual Account BCA',
                                child: Text('VA BCA'),
                              ),
                              DropdownMenuItem(
                                value: 'Virtual Account Mandiri',
                                child: Text('VA Mandiri'),
                              ),
                              DropdownMenuItem(
                                value: 'Saldo KAIPay',
                                child: Text('Saldo KAIPay'),
                              ),
                            ],
                            onChanged: (v) {
                              if (v != null) {
                                setModalState(() => paymentMethod = v);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: selectedStatus,
                            decoration: AdminTheme.makeInputDecoration(
                              labelText: 'Status',
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'Sudah Dibayar',
                                child: Text('Sudah Dibayar'),
                              ),
                              DropdownMenuItem(
                                value: 'Menunggu Pembayaran',
                                child: Text('Menunggu Pembayaran'),
                              ),
                            ],
                            onChanged: (v) {
                              if (v != null) {
                                setModalState(() => selectedStatus = v);
                              }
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
                                final pName = nameCtrl.text.trim();
                                final pNik = nikCtrl.text.trim();
                                if (pName.isEmpty || pNik.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Nama dan NIK penumpang wajib diisi.',
                                      ),
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                  return;
                                }
                                final total =
                                    int.tryParse(amountCtrl.text.trim()) ??
                                        selectedSchedule.fare.round();
                                setModalState(() => saving = true);

                                final res =
                                    await AdminService.createManualBooking(
                                  passengerName: pName,
                                  passengerEmail: emailCtrl.text.trim().isEmpty
                                      ? 'loket@tka.id'
                                      : emailCtrl.text.trim(),
                                  passengerPhone: phoneCtrl.text.trim(),
                                  passengerNik: pNik,
                                  schedule: selectedSchedule,
                                  wagonClass: selectedClass,
                                  seatNumber: seatCtrl.text.trim().isEmpty
                                      ? '1A'
                                      : seatCtrl.text.trim(),
                                  travelDate: dateCtrl.text.trim(),
                                  totalAmount: total,
                                  status: selectedStatus,
                                  paymentMethod: paymentMethod,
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
                          saving ? 'Memproses...' : 'Terbitkan Tiket Booking',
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

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 115,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AdminTheme.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              style: const TextStyle(
                fontSize: 12,
                color: AdminTheme.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredBookings;
    final pendingCount =
        _bookings.where((b) => b.status == 'Menunggu Pembayaran').length;
    final paidCount =
        _bookings.where((b) => b.status == 'Sudah Dibayar').length;
    final doneCount =
        _bookings.where((b) => b.status == 'Perjalanan Selesai').length;
    final totalRevenue = _bookings
        .where(
          (b) =>
              b.status == 'Sudah Dibayar' || b.status == 'Perjalanan Selesai',
        )
        .fold<double>(0.0, (sum, b) => sum + b.amount);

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
                    Text('Manajemen Pemesanan', style: AdminTheme.headingL),
                    SizedBox(height: 4),
                    Text(
                      'Live tabel public.bookings • Sinkron ke Daftar Pesanan, Tiket Saya & Refund User',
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
                onPressed: _showCreateManualBookingModal,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Pesanan Baru'),
              ),
            ],
          ),
          const SizedBox(height: 16),

          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildStatCard(
                  'Total Order',
                  '${_bookings.length}',
                  AdminTheme.deepNavy,
                ),
                const SizedBox(width: 10),
                _buildStatCard(
                  'Menunggu Bayar',
                  '$pendingCount',
                  AdminTheme.warning,
                ),
                const SizedBox(width: 10),
                _buildStatCard(
                  'Sudah Dibayar',
                  '$paidCount',
                  AdminTheme.success,
                ),
                const SizedBox(width: 10),
                _buildStatCard(
                  'Selesai Boarding',
                  '$doneCount',
                  const Color(0xFF0284C7),
                ),
                const SizedBox(width: 10),
                _buildStatCard(
                  'Omzet Valid',
                  'Rp ${AdminTheme.formatCompactCurrency(totalRevenue.toDouble())}',
                  AdminTheme.orange,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          AdminSearchBar(
            controller: _searchCtrl,
            hintText: 'Cari kode PNR, nama penumpang, kereta, atau rute...',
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
              title: 'Tidak Ada Data Pemesanan',
              description:
                  'Belum ada pemesanan pada tabel bookings yang sesuai filter.',
              onReset: () {
                _searchCtrl.clear();
                setState(() => _selectedStatus = 'Semua');
              },
            )
          else
            ...filtered.map(_buildBookingCard),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, Color accent) {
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

  Widget _buildBookingCard(BookingTransactionItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: AdminTheme.elevatedCardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                item.bookingId,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AdminTheme.deepNavy,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '• ${item.travelDate}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AdminTheme.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              AdminStatusBadge(status: item.status),
            ],
          ),
          const SizedBox(height: 10),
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
            '${item.route} • ${item.wagonClass} (${item.seatNumber})',
            style: const TextStyle(
              fontSize: 12,
              color: AdminTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.person_outline,
                size: 15,
                color: AdminTheme.textMuted,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${item.passengerName} (${item.passengerEmail})',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AdminTheme.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                'Rp ${AdminTheme.formatCurrency(item.amount.toDouble())}',
                style: const TextStyle(
                  fontSize: 14,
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
                  'Metode: ${item.paymentMethod}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AdminTheme.textMuted,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => _showBookingDetailModal(item),
                icon: const Icon(Icons.manage_accounts_outlined, size: 16),
                label: const Text('Detail & Status'),
              ),
              IconButton(
                tooltip: 'Hapus Pemesanan',
                onPressed: () => _deleteBooking(item),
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
