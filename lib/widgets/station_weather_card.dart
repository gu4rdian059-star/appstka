import 'package:flutter/material.dart';

import '../services/weather_service.dart';

/// Kartu Prakiraan Cuaca lengkap untuk halaman Detail Stasiun.
class StationWeatherCard extends StatefulWidget {
  final String stationCode;
  final String stationName;
  final String city;
  final double? latitude;
  final double? longitude;

  const StationWeatherCard({
    super.key,
    required this.stationCode,
    required this.stationName,
    this.city = '',
    this.latitude,
    this.longitude,
  });

  @override
  State<StationWeatherCard> createState() => _StationWeatherCardState();
}

class _StationWeatherCardState extends State<StationWeatherCard> {
  StationWeatherForecast? _forecast;
  bool _isLoading = true;
  bool _hasFailed = false;

  @override
  void initState() {
    super.initState();
    _loadWeather();
  }

  @override
  void didUpdateWidget(covariant StationWeatherCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.stationCode != widget.stationCode ||
        oldWidget.latitude != widget.latitude ||
        oldWidget.longitude != widget.longitude) {
      _loadWeather();
    }
  }

  Future<void> _loadWeather({bool forceRefresh = false}) async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _hasFailed = false;
    });

    final result = await WeatherService.getWeatherForStation(
      stationCode: widget.stationCode,
      stationName: widget.stationName,
      latitude: widget.latitude,
      longitude: widget.longitude,
      forceRefresh: forceRefresh,
    );

    if (!mounted) return;
    setState(() {
      _forecast = result;
      _isLoading = false;
      _hasFailed = result == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final locationLabel = widget.city.isNotEmpty
        ? '${widget.stationName} (${widget.city})'
        : widget.stationName;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.wb_sunny_rounded,
                size: 18,
                color: Color(0xFFF26716),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Prakiraan Cuaca Stasiun',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF062056),
                      ),
                    ),
                    Text(
                      locationLabel,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Perbarui cuaca',
                onPressed:
                    _isLoading ? null : () => _loadWeather(forceRefresh: true),
                icon: Icon(
                  Icons.refresh_rounded,
                  size: 18,
                  color: _isLoading
                      ? Colors.grey.shade400
                      : const Color(0xFF062056),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFFF26716),
                    ),
                  ),
                  SizedBox(width: 10),
                  Text(
                    'Memuat prakiraan cuaca Open-Meteo...',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            )
          else if (_hasFailed || _forecast == null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.cloud_off_rounded,
                    size: 18,
                    color: Color(0xFF64748B),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Data cuaca sedang tidak dapat dimuat. Pastikan koneksi internet aktif.',
                      style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _loadWeather(forceRefresh: true),
                    child: const Text('Coba Lagi'),
                  ),
                ],
              ),
            )
          else
            _buildLoadedBody(_forecast!),
        ],
      ),
    );
  }

  Widget _buildLoadedBody(StationWeatherForecast weather) {
    final accent = WeatherService.accentColorForKey(weather.iconKey);
    final icon = WeatherService.iconForKey(weather.iconKey);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: accent.withValues(alpha: 0.22)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 28, color: accent),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '${weather.temperatureC.round()}°C',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF062056),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            weather.conditionLabel,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: accent,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Terasa ${weather.apparentTempC.round()}°C • Kelembaban ${weather.humidity}% • Angin ${weather.windSpeedKmh.toStringAsFixed(0)} km/j',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (weather.rainWarning) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFE0F2FE),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF7DD3FC)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.umbrella_rounded,
                  size: 16,
                  color: Color(0xFF0369A1),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Peluang hujan ${weather.precipitationProbability}% di sekitar stasiun. Siapkan payung/jas hujan menuju stasiun.',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0C4A6E),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (weather.hourlyPreview.isNotEmpty) ...[
          const SizedBox(height: 12),
          const Text(
            'Prakiraan Per Jam Berikutnya (WIB)',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF475569),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 76,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: weather.hourlyPreview.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final slot = weather.hourlyPreview[index];
                final slotColor = WeatherService.accentColorForKey(
                  slot.iconKey,
                );
                return Container(
                  width: 68,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        slot.time,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF475569),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Icon(
                        WeatherService.iconForKey(slot.iconKey),
                        size: 16,
                        color: slotColor,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${slot.temperatureC.round()}° • ${slot.precipitationProbability}%',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF062056),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}

/// Kartu ringkas Cuaca Asal → Tujuan untuk Tiket Saya & Hasil Pencarian Kereta.
class RouteWeatherSummaryCard extends StatefulWidget {
  final String originCode;
  final String originName;
  final String destCode;
  final String destName;

  const RouteWeatherSummaryCard({
    super.key,
    required this.originCode,
    required this.originName,
    required this.destCode,
    required this.destName,
  });

  @override
  State<RouteWeatherSummaryCard> createState() =>
      _RouteWeatherSummaryCardState();
}

class _RouteWeatherSummaryCardState extends State<RouteWeatherSummaryCard> {
  StationWeatherForecast? _originWeather;
  StationWeatherForecast? _destWeather;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRouteWeather();
  }

  @override
  void didUpdateWidget(covariant RouteWeatherSummaryCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.originCode != widget.originCode ||
        oldWidget.destCode != widget.destCode) {
      _loadRouteWeather();
    }
  }

  Future<void> _loadRouteWeather({bool forceRefresh = false}) async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    final results = await Future.wait([
      WeatherService.getWeatherForStation(
        stationCode: widget.originCode,
        stationName: widget.originName,
        forceRefresh: forceRefresh,
      ),
      WeatherService.getWeatherForStation(
        stationCode: widget.destCode,
        stationName: widget.destName,
        forceRefresh: forceRefresh,
      ),
    ]);

    if (!mounted) return;
    setState(() {
      _originWeather = results[0];
      _destWeather = results[1];
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final errHint = WeatherService.lastError;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: _isLoading
          ? const Row(
              children: [
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color(0xFF0256B8),
                  ),
                ),
                SizedBox(width: 8),
                Text(
                  'Memuat prakiraan cuaca stasiun asal & tujuan...',
                  style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                ),
              ],
            )
          : (_originWeather == null && _destWeather == null)
              ? Row(
                  children: [
                    const Icon(
                      Icons.cloud_off_rounded,
                      size: 16,
                      color: Color(0xFF64748B),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        errHint != null && errHint.isNotEmpty
                            ? 'Cuaca ${widget.originCode} → ${widget.destCode} gagal dimuat ($errHint)'
                            : 'Cuaca ${widget.originCode} → ${widget.destCode} belum tersedia',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF64748B),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    InkWell(
                      onTap: () => _loadRouteWeather(forceRefresh: true),
                      borderRadius: BorderRadius.circular(8),
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(
                          Icons.refresh_rounded,
                          size: 16,
                          color: Color(0xFF0256B8),
                        ),
                      ),
                    ),
                  ],
                )
              : Row(
              children: [
                Expanded(
                  child: _buildStationWeatherChip(
                    label: 'Asal (${widget.originCode})',
                    weather: _originWeather,
                  ),
                ),
                Container(
                  width: 1,
                  height: 30,
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  color: const Color(0xFFCBD5E1),
                ),
                Expanded(
                  child: _buildStationWeatherChip(
                    label: 'Tujuan (${widget.destCode})',
                    weather: _destWeather,
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildStationWeatherChip({
    required String label,
    required StationWeatherForecast? weather,
  }) {
    if (weather == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: Color(0xFF64748B),
            ),
          ),
          const Text(
            'Cuaca tidak tersedia',
            style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
          ),
        ],
      );
    }

    final color = WeatherService.accentColorForKey(weather.iconKey);
    return Row(
      children: [
        Icon(WeatherService.iconForKey(weather.iconKey), size: 20, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF64748B),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                '${weather.temperatureC.round()}°C • ${weather.conditionLabel}',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF062056),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

