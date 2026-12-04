import 'package:flutter/material.dart';

import '../theme/admin_theme.dart';
import '../widgets/admin_drawer.dart';
import '../widgets/admin_kpi_card.dart';
import '../widgets/admin_status_badge.dart';

/// Master Page: Dashboard Utama (Pusat Kendali Operasi Terpadu).
/// Tersinkronisasi real-time dengan tabel Supabase:
/// `bookings`, `payments`, `train_schedules`, `trains`, `stations`, dan `users`.
class DashboardUtamaScreen extends StatefulWidget {
  final ValueChanged<AdminMenuKey>? onNavigateMenu;

  const DashboardUtamaScreen({
    super.key,
    this.onNavigateMenu,
  });

  @override
  State<DashboardUtamaScreen> createState() => _DashboardUtamaScreenState();
}

class _DashboardUtamaScreenState extends State<DashboardUtamaScreen> {
  String _selectedStatusFilter = 'Semua';
  bool _isLoading = true;
  AdminDashboardSnapshot? _snapshot;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    final snap = await AdminService.getDashboardSnapshot();
    if (!mounted) return;
    setState(() {
      _snapshot = snap;
      _isLoading = false;
    });
  }

  void _openBoardingValidationDialog() {
    final pnrCtrl = TextEditingController();
    bool isSubmitting = false;
    String? errorMsg;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text(
            'Validasi Boarding Pass (Gate)',
            style: AdminTheme.headingL,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Masukkan Kode Booking (PNR) dari tiket user untuk memverifikasi tiket dan menandai perjalanan selesai di tabel bookings.',
                style: TextStyle(
                  fontSize: 11.5,
                  color: AdminTheme.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: pnrCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: AdminTheme.makeInputDecoration(
                  hintText: 'Contoh: TKA-9921XB',
                ),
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
            ],
          ),
          actions: [
            TextButton(
              onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: isSubmitting
                  ? null
                  : () async {
                      final code = pnrCtrl.text.trim();
                      if (code.isEmpty) {
                        setDialogState(
                          () => errorMsg = 'Kode booking wajib diisi!',
                        );
                        return;
                      }
                      setDialogState(() {
                        isSubmitting = true;
                        errorMsg = null;
                      });
                      final res =
                          await AdminService.verifyAndCompleteBoarding(code);
                      if (!ctx.mounted) return;
                      if (res.success) {
                        Navigator.pop(ctx);
                        await _loadData();
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(res.message),
                            backgroundColor: AdminTheme.success,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      } else {
                        setDialogState(() {
                          isSubmitting = false;
                          errorMsg = res.message;
                        });
                      }
                    },
              style: AdminTheme.primaryButton,
              child: isSubmitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Validasi & Selesaikan'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final metrics = _snapshot?.metrics;
    final schedules = _snapshot?.schedules ?? const <TrainScheduleItem>[];

    final filteredTrains = _selectedStatusFilter == 'Semua'
        ? schedules
        : schedules.where((t) {
            return t.status.toLowerCase().contains(
              _selectedStatusFilter.toLowerCase(),
            );
          }).toList();

    return RefreshIndicator(
      onRefresh: _loadData,
      color: AdminTheme.orange,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
        children: [
          _buildHeroCard(metrics),

          const SizedBox(height: 16),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'INDIKATOR KINERJA UTAMA (KPI)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AdminTheme.textSecondary,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _isLoading
                    ? 'Memuat Supabase...'
                    : (metrics?.isConnected == true
                        ? 'Sinkron Supabase'
                        : 'Mode Offline'),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: metrics?.isConnected == true
                      ? AdminTheme.success
                      : AdminTheme.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _buildKpiGrid(metrics),

          const SizedBox(height: 20),

          const Text(
            'AKSI CEPAT DISPATCHER OCC',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: AdminTheme.textSecondary,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 10),
          _buildQuickActions(),

          const SizedBox(height: 20),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: AdminTheme.success,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Flexible(
                      child: Text(
                        'MONITORING JADWAL PERJALANAN (DB)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AdminTheme.textPrimary,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () {
                  widget.onNavigateMenu?.call(AdminMenuKey.jadwalPerjalanan);
                },
                child: Text(
                  'Lihat Semua (${schedules.length})',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AdminTheme.deepNavy,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          _buildStatusFilterBar(),

          const SizedBox(height: 10),

          if (_isLoading && schedules.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: CircularProgressIndicator(color: AdminTheme.deepNavy),
              ),
            )
          else if (filteredTrains.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: AdminTheme.elevatedCardDecoration,
              child: const Center(
                child: Text(
                  'Belum ada jadwal perjalanan pada filter ini.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AdminTheme.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            )
          else
            ...filteredTrains.take(6).map((train) => _buildTrainCard(train)),
        ],
      ),
    );
  }

  Widget _buildHeroCard(AdminOverviewMetrics? m) {
    final isConnected = m?.isConnected ?? false;
    final syncTime = m?.syncTime ?? DateTime.now();
    final timeStr =
        '${syncTime.hour.toString().padLeft(2, '0')}:${syncTime.minute.toString().padLeft(2, '0')} WIB';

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
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: isConnected ? AdminTheme.success : AdminTheme.warning,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        isConnected
                            ? 'SUPABASE CLOUD TERHUBUNG'
                            : 'MENUNGGU KONEKSI DATABASE',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF38BDF8),
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Sync $timeStr',
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          const Text(
            'Pusat Kendali Operasi Terpadu',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Seluruh data armada, stasiun, jadwal, pemesanan, pembayaran & akun tersinkronisasi langsung dengan database User.',
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w400,
              color: Color(0xFFCBD5E1),
              height: 1.35,
            ),
          ),

          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: _buildTelemetryBox(
                  title: 'Stasiun Aktif',
                  value: '${m?.totalStations ?? 0} Stasiun',
                  indicatorColor: AdminTheme.success,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildTelemetryBox(
                  title: 'Jadwal Aktif',
                  value: '${m?.totalSchedules ?? 0} Jadwal',
                  indicatorColor: const Color(0xFF38BDF8),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildTelemetryBox(
                  title: 'Total Akun User',
                  value: '${m?.registeredUsers ?? 0} Akun',
                  indicatorColor: AdminTheme.orange,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTelemetryBox({
    required String title,
    required String value,
    required Color indicatorColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  color: indicatorColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiGrid(AdminOverviewMetrics? m) {
    final totalBookings = m?.totalBookings ?? 0;
    final activeTickets = m?.activeTickets ?? 0;
    final occupancy = m?.occupancyRate ?? 0;
    final revenue = m?.totalRevenue ?? 0;
    final activeTrains = m?.activeTrains ?? 0;
    final totalTrains = m?.totalTrains ?? 0;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: AdminKpiCard(
                title: 'Total Pemesanan',
                value: '$totalBookings',
                trendText: '$activeTickets Aktif',
                subtitle: 'tabel bookings',
                isTrendPositive: true,
                icon: Icons.confirmation_number_outlined,
                onTap: () {
                  widget.onNavigateMenu?.call(AdminMenuKey.manajemenPemesanan);
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AdminKpiCard(
                title: 'Okupansi Kursi',
                value: '$occupancy%',
                trendText: '${m?.totalSchedules ?? 0} Jadwal',
                subtitle: 'train_schedules',
                isTrendPositive: true,
                icon: Icons.airline_seat_recline_extra_outlined,
                iconColor: AdminTheme.orange,
                onTap: () {
                  widget.onNavigateMenu?.call(AdminMenuKey.tarifKelas);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: AdminKpiCard(
                title: 'Total Pembayaran',
                value: AdminTheme.formatCompactRupiah(revenue),
                trendText: '${m?.paidTransactions ?? 0} Lunas',
                subtitle: 'tabel payments',
                isTrendPositive: true,
                icon: Icons.account_balance_wallet_outlined,
                onTap: () {
                  widget.onNavigateMenu?.call(AdminMenuKey.manajemenPembayaran);
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AdminKpiCard(
                title: 'Armada Kereta Aktif',
                value: '$activeTrains / $totalTrains unit',
                trendText: totalTrains > 0
                    ? '${((activeTrains / totalTrains) * 100).round()}%'
                    : '0%',
                subtitle: 'tabel trains',
                isTrendPositive: true,
                icon: Icons.train_outlined,
                onTap: () {
                  widget.onNavigateMenu?.call(AdminMenuKey.dataKereta);
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickActions() {
    return Row(
      children: [
        Expanded(
          child: _buildQuickActionItem(
            icon: Icons.calendar_today_rounded,
            title: 'Buat Jadwal\nBaru',
            subtitle: 'train_schedules',
            onTap: () {
              widget.onNavigateMenu?.call(AdminMenuKey.jadwalPerjalanan);
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildQuickActionItem(
            icon: Icons.qr_code_scanner_rounded,
            title: 'Validasi\nBoarding',
            subtitle: 'Gate check-in',
            onTap: _openBoardingValidationDialog,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildQuickActionItem(
            icon: Icons.sync_rounded,
            title: 'Refresh\nDatabase',
            subtitle: 'Sync Supabase',
            onTap: _loadData,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActionItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: AdminTheme.elevatedCardDecoration,
      child: Material(
        color: Colors.transparent,
        borderRadius: AdminTheme.cardRadius,
        child: InkWell(
          onTap: onTap,
          borderRadius: AdminTheme.cardRadius,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            child: Column(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AdminTheme.background,
                    shape: BoxShape.circle,
                    border: Border.all(color: AdminTheme.border),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    icon,
                    size: 18,
                    color: AdminTheme.deepNavy,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: AdminTheme.textPrimary,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 9,
                    color: AdminTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusFilterBar() {
    final filters = [
      'Semua',
      'Tepat Waktu',
      'Boarding',
      'Terlambat',
      'Persiapan',
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((f) {
          final isSelected = _selectedStatusFilter == f;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () => setState(() => _selectedStatusFilter = f),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isSelected ? AdminTheme.deepNavy : Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isSelected ? AdminTheme.deepNavy : AdminTheme.border,
                  ),
                ),
                child: Text(
                  f,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected ? Colors.white : AdminTheme.textSecondary,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildTrainCard(TrainScheduleItem train) {
    final cap = train.capacity > 0 ? train.capacity : 500;
    final used = (cap - train.availableSeats).clamp(0, cap);
    final pct = (used / cap).clamp(0.0, 1.0);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: AdminTheme.elevatedCardDecoration,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: AdminTheme.deepNavy,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  train.trainNumber,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      train.trainName,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AdminTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${train.origin} → ${train.destination}',
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AdminTheme.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              AdminStatusBadge(status: train.status),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Ketersediaan Kursi',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: AdminTheme.textMuted,
                ),
              ),
              Text(
                'Tersisa ${train.availableSeats} / $cap Kursi',
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: AdminTheme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 5,
              backgroundColor: AdminTheme.border,
              valueColor: AlwaysStoppedAnimation<Color>(
                pct >= 0.9 ? AdminTheme.orange : AdminTheme.success,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AdminTheme.background,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Berangkat: ${train.departureTime}',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AdminTheme.textPrimary,
                  ),
                ),
                Text(
                  'Tarif: ${AdminTheme.formatRupiah(train.baseFare.toDouble())}',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: AdminTheme.deepNavy,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
