import 'package:flutter/material.dart';
import '../theme/admin_theme.dart';
import '../widgets/admin_kpi_card.dart';
import '../widgets/admin_status_badge.dart';
import '../widgets/admin_drawer.dart';

/// Master Page: Dashboard Utama (Pusat Kendali Operasi Terpadu).
/// Standard visual master reference across the entire TKA Operations platform.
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

  final List<Map<String, dynamic>> _monitoringTrains = [
    {
      'code': 'KA 2',
      'name': 'Argo Bromo Anggrek',
      'origin': 'Gambir (GMR)',
      'destination': 'Surabaya Pasarturi (SBI)',
      'status': 'Tepat Waktu',
      'occupancyPct': 0.96,
      'occupancyText': '96% (392 / 400 Kursi)',
      'location': 'Petak Cirebon — Brebes',
      'eta': '19:15 WIB',
      'isDeparted': true,
    },
    {
      'code': 'KA 67',
      'name': 'Taksaka Pagi',
      'origin': 'Gambir (GMR)',
      'destination': 'Yogyakarta (YK)',
      'status': 'Boarding',
      'occupancyPct': 1.0,
      'occupancyText': '100% (Penuh / 380 Kursi)',
      'location': 'Verifikasi Gate 3 Gambir',
      'eta': 'Berangkat: 20:00 WIB',
      'isDeparted': false,
    },
    {
      'code': 'KA 205A',
      'name': 'Mutiara Timur',
      'origin': 'Surabaya Gubeng (SGU)',
      'destination': 'Ketapang (KTG)',
      'status': 'Persiapan',
      'occupancyPct': 0.74,
      'occupancyText': '74% (296 / 400 Kursi)',
      'location': 'Pemeriksaan Teknis Depo SGU',
      'eta': 'Jadwal: 15:30 WIB',
      'isDeparted': false,
    },
    {
      'code': 'KA 38',
      'name': 'Argo Parahyangan',
      'origin': 'Gambir (GMR)',
      'destination': 'Bandung (BD)',
      'status': 'Dalam Perjalanan',
      'occupancyPct': 0.91,
      'occupancyText': '91% (364 / 400 Kursi)',
      'location': 'Posisi: Melintas Sasaksaat',
      'eta': 'ETA: 18:48 WIB',
      'isDeparted': true,
    },
  ];

  @override
  Widget build(BuildContext context) {
    final filteredTrains = _selectedStatusFilter == 'Semua'
        ? _monitoringTrains
        : _monitoringTrains.where((t) {
            final s = (t['status'] as String).toLowerCase();
            return s.contains(_selectedStatusFilter.toLowerCase());
          }).toList();

    return RefreshIndicator(
      onRefresh: () async {
        await Future.delayed(const Duration(milliseconds: 600));
        if (mounted) setState(() {});
      },
      color: AdminTheme.orange,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
        children: [
          // 1. HERO CARD: Pusat Kendali Operasi Terpadu (Deep Navy)
          _buildHeroCard(),

          const SizedBox(height: 16),

          // 2. INDIKATOR KINERJA UTAMA (KPI GRID 2x2)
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
                'Pembaruan otomatis',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: AdminTheme.textMuted.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _buildKpiGrid(),

          const SizedBox(height: 20),

          // 3. AKSI CEPAT DISPATCHER OCC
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

          // 4. MONITORING PERJALANAN HARI INI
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
                        color: Color(0xFF10B981),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Flexible(
                      child: Text(
                        'MONITORING PERJALANAN HARI INI',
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
                child: const Text(
                  'Lihat Semua (36)',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AdminTheme.deepNavy,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Filter pills
          _buildStatusFilterBar(),

          const SizedBox(height: 10),

          // Train monitoring cards list
          ...filteredTrains.map((train) => _buildTrainCard(train)),
        ],
      ),
    );
  }

  // ============================================================================
  // HERO CARD COMPONENT
  // ============================================================================

  Widget _buildHeroCard() {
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
          // Live Telemetry row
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
                      decoration: const BoxDecoration(
                        color: Color(0xFF10B981),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Flexible(
                      child: Text(
                        'LIVE TELEMETRI TERPUSAT',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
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
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    '14:42:08 WIB',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'Shift Siang (02)',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Main Header Text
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
          const Text(
            'Seluruh koridor Jawa aktif beroperasi normal tanpa kendala sinyal.',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w400,
              color: Color(0xFFCBD5E1),
              height: 1.35,
            ),
          ),

          const SizedBox(height: 14),

          // Telemetry 3 Box Row
          Row(
            children: [
              Expanded(
                child: _buildTelemetryBox(
                  title: 'Kecepatan Rata2',
                  value: '112 km/jam',
                  indicatorColor: const Color(0xFF10B981),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildTelemetryBox(
                  title: 'Jalur Aktif',
                  value: '98.2% 184 KA',
                  indicatorColor: const Color(0xFF38BDF8),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildTelemetryBox(
                  title: 'Sinyal & ATS',
                  value: '100% Stabil',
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

  // ============================================================================
  // KPI GRID (2x2)
  // ============================================================================

  Widget _buildKpiGrid() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: AdminKpiCard(
                title: 'Pemesanan Hari Ini',
                value: '1.482',
                trendText: '+12.4%',
                subtitle: 'vs kemarin',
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
                value: '94.2%',
                trendText: 'Peak Season',
                subtitle: 'Kapasitas',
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
                title: 'Pendapatan / GMV',
                value: 'Rp 412,85 Jt',
                trendText: '98.6%',
                subtitle: 'settlement',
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
                title: 'Armada Siap Operasi',
                value: '36 / 38 unit',
                trendText: '94.7%',
                subtitle: 'Kesiapan',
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

  // ============================================================================
  // QUICK ACTIONS
  // ============================================================================

  Widget _buildQuickActions() {
    return Row(
      children: [
        Expanded(
          child: _buildQuickActionItem(
            icon: Icons.calendar_today_rounded,
            title: 'Buat Jadwal\nCepat',
            subtitle: 'Penjadwalan',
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
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Membuka scanner validasi boarding pass'),
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: AdminTheme.deepNavy,
                ),
              );
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildQuickActionItem(
            icon: Icons.sensors_rounded,
            title: 'Cek Anomali\nRel',
            subtitle: 'Sensor getaran',
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Sensor telemetri rel: Normal (0 anomali)'),
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: Color(0xFF10B981),
                ),
              );
            },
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

  // ============================================================================
  // STATUS FILTER BAR & TRAIN CARDS
  // ============================================================================

  Widget _buildStatusFilterBar() {
    final filters = ['Semua', 'Tepat Waktu', 'Boarding', 'Persiapan'];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((f) {
          final isSelected = _selectedStatusFilter == f;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () {
                setState(() {
                  _selectedStatusFilter = f;
                });
              },
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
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

  Widget _buildTrainCard(Map<String, dynamic> train) {
    final String code = train['code'];
    final String name = train['name'];
    final String origin = train['origin'];
    final String dest = train['destination'];
    final String status = train['status'];
    final double occupancyPct = train['occupancyPct'];
    final String occupancyText = train['occupancyText'];
    final String location = train['location'];
    final String eta = train['eta'];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: AdminTheme.elevatedCardDecoration,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Train Code + Route + Status Badge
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
                  code,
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
                      name,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AdminTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$origin → $dest',
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AdminTheme.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              AdminStatusBadge(status: status),
            ],
          ),

          const SizedBox(height: 10),

          // Occupancy bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Okupansi Penumpang',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: AdminTheme.textMuted,
                ),
              ),
              Text(
                occupancyText,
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
              value: occupancyPct,
              minHeight: 5,
              backgroundColor: AdminTheme.border,
              valueColor: AlwaysStoppedAnimation<Color>(
                occupancyPct >= 1.0
                    ? AdminTheme.orange
                    : const Color(0xFF10B981),
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Footer: Realtime Location & ETA
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AdminTheme.background,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Icon(
                        Icons.my_location_rounded,
                        size: 13,
                        color: AdminTheme.deepNavy,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          location,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AdminTheme.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  eta,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AdminTheme.textSecondary,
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
