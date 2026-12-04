import 'dart:async';

import 'package:flutter/foundation.dart';

import 'security_guard.dart';
import 'session_service.dart';
import 'supabase_service.dart';
import 'user_db_service.dart';

/// Standard result wrapper for Admin CRUD operations against Supabase.
class AdminMutationResult<T> {
  final bool success;
  final String message;
  final T? data;

  const AdminMutationResult({
    required this.success,
    required this.message,
    this.data,
  });
}

/// 1. Dashboard Overview Metrics (live from Supabase tables)
class AdminOverviewMetrics {
  final double totalRevenue;
  final int paidTransactions;
  final int totalBookings;
  final int activeTickets;
  final int waitingBookings;
  final int cancelledBookings;
  final int completedBookings;
  final int activeTrains;
  final int totalTrains;
  final int totalStations;
  final int totalSchedules;
  final int occupancyRate;
  final int registeredUsers;
  final DateTime syncTime;
  final bool isConnected;

  const AdminOverviewMetrics({
    required this.totalRevenue,
    required this.paidTransactions,
    required this.totalBookings,
    required this.activeTickets,
    required this.waitingBookings,
    required this.cancelledBookings,
    required this.completedBookings,
    required this.activeTrains,
    required this.totalTrains,
    required this.totalStations,
    required this.totalSchedules,
    required this.occupancyRate,
    required this.registeredUsers,
    required this.syncTime,
    required this.isConnected,
  });
}

class AdminDashboardSnapshot {
  final AdminOverviewMetrics metrics;
  final List<TrainScheduleItem> schedules;
  final List<BookingTransactionItem> recentBookings;

  const AdminDashboardSnapshot({
    required this.metrics,
    required this.schedules,
    required this.recentBookings,
  });
}

/// 2. Master Kereta Api -> public.trains
class AdminTrainItem {
  final String id;
  final String trainCode;
  final String trainName;
  final String trainType; // ANTAR_KOTA, LOKAL, KOMUTER, BANDARA
  final String description;
  final String? imageUrl;
  final bool isActive;
  final DateTime createdAt;

  const AdminTrainItem({
    required this.id,
    required this.trainCode,
    required this.trainName,
    required this.trainType,
    required this.description,
    this.imageUrl,
    required this.isActive,
    required this.createdAt,
  });

  factory AdminTrainItem.fromMap(Map<String, dynamic> map) {
    return AdminTrainItem(
      id: (map['id'] ?? '').toString(),
      trainCode: (map['train_code'] ?? '').toString(),
      trainName: (map['train_name'] ?? '').toString(),
      trainType: (map['train_type'] ?? 'ANTAR_KOTA').toString(),
      description: (map['description'] ?? '').toString(),
      imageUrl: map['image_url']?.toString(),
      isActive: map['is_active'] is bool ? map['is_active'] as bool : true,
      createdAt:
          DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toInsertMap() => SecurityGuard.sanitizePayload({
    'train_code': trainCode.trim().toUpperCase(),
    'train_name': trainName.trim(),
    'train_type': trainType.trim().toUpperCase(),
    'description': description.trim(),
    if (imageUrl != null && imageUrl!.trim().isNotEmpty)
      'image_url': imageUrl!.trim(),
    'is_active': isActive,
  }, SecurityGuard.trainsColumns);

  Map<String, dynamic> toUpdateMap() => SecurityGuard.sanitizePayload({
    'train_code': trainCode.trim().toUpperCase(),
    'train_name': trainName.trim(),
    'train_type': trainType.trim().toUpperCase(),
    'description': description.trim(),
    if (imageUrl != null) 'image_url': imageUrl,
    'is_active': isActive,
  }, SecurityGuard.trainsColumns);
}

/// 3. Master Stasiun -> public.stations
class AdminStationItem {
  final String code;
  final String name;
  final String city;
  final String region;
  final DateTime createdAt;

  const AdminStationItem({
    required this.code,
    required this.name,
    required this.city,
    required this.region,
    required this.createdAt,
  });

  factory AdminStationItem.fromMap(Map<String, dynamic> map) {
    return AdminStationItem(
      code: (map['code'] ?? '').toString().trim().toUpperCase(),
      name: (map['name'] ?? '').toString().trim(),
      city: (map['city'] ?? '').toString().trim(),
      region: (map['region'] ?? 'Jawa').toString().trim(),
      createdAt:
          DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toSupabaseMap() => SecurityGuard.sanitizePayload({
    'code': code.trim().toUpperCase(),
    'name': name.trim(),
    'city': city.trim(),
    'region': region.trim(),
  }, SecurityGuard.stationsColumns);
}

/// 4. Data Rute & Koridor (derived from public.train_schedules + public.stations)
class AdminRouteCorridorItem {
  final String corridorKey; // e.g. GMR->SBI
  final String originCode;
  final String originName;
  final String originCity;
  final String destCode;
  final String destName;
  final String destCity;
  final String region;
  final String duration;
  final int minFare;
  final int maxFare;
  final int tripsCount;
  final List<String> trainNames;
  final List<String> scheduleIds;

  const AdminRouteCorridorItem({
    required this.corridorKey,
    required this.originCode,
    required this.originName,
    required this.originCity,
    required this.destCode,
    required this.destName,
    required this.destCity,
    required this.region,
    required this.duration,
    required this.minFare,
    required this.maxFare,
    required this.tripsCount,
    required this.trainNames,
    required this.scheduleIds,
  });
}

/// 5. Jadwal Perjalanan & Tarif -> public.train_schedules
class TrainScheduleItem {
  final String id;
  final String trainNumber;
  final String trainName;
  final String category;
  final String originCode;
  final String originName;
  final String originCity;
  final String destCode;
  final String destName;
  final String destCity;
  final String origin;
  final String destination;
  final String departureTime;
  final String arrivalTime;
  final String duration;
  final String status;
  final int capacity;
  final int bookedSeats;
  final int availableSeats;
  final int baseFare;
  final double fare;
  final List<String> availableClasses;
  final DateTime createdAt;

  const TrainScheduleItem({
    required this.id,
    required this.trainNumber,
    required this.trainName,
    required this.category,
    this.originCode = '',
    this.originName = '',
    this.originCity = '',
    this.destCode = '',
    this.destName = '',
    this.destCity = '',
    required this.origin,
    required this.destination,
    required this.departureTime,
    required this.arrivalTime,
    this.duration = '6j 00m',
    required this.status,
    required this.capacity,
    required this.bookedSeats,
    this.availableSeats = 50,
    this.baseFare = 250000,
    required this.fare,
    this.availableClasses = const ['Eksekutif', 'Ekonomi'],
    DateTime? createdAt,
  }) : createdAt = createdAt ?? const _EpochDateTime();

  factory TrainScheduleItem.fromMap(Map<String, dynamic> m) {
    final oCode = (m['origin_code'] ?? '').toString().trim().toUpperCase();
    final oName = (m['origin_name'] ?? '').toString().trim();
    final oCity = (m['origin_city'] ?? '').toString().trim();
    final dCode = (m['dest_code'] ?? '').toString().trim().toUpperCase();
    final dName = (m['dest_name'] ?? '').toString().trim();
    final dCity = (m['dest_city'] ?? '').toString().trim();

    final originDisplay =
        (m['origin'] ?? '').toString().trim().isNotEmpty
            ? m['origin'].toString().trim()
            : (oName.isNotEmpty ? '$oName ($oCode)' : oCode);
    final destDisplay =
        (m['destination'] ?? '').toString().trim().isNotEmpty
            ? m['destination'].toString().trim()
            : (dName.isNotEmpty ? '$dName ($dCode)' : dCode);

    final parsedBaseFare =
        int.tryParse(m['base_fare']?.toString() ?? '') ??
        num.tryParse(m['fare']?.toString() ?? '')?.round() ??
        250000;
    final parsedFare =
        double.tryParse(m['fare']?.toString() ?? '') ??
        parsedBaseFare.toDouble();

    final parsedClasses =
        (m['available_classes'] is List)
            ? (m['available_classes'] as List)
                .map((e) => e.toString())
                .where((e) => e.isNotEmpty)
                .toList()
            : <String>['Eksekutif', 'Ekonomi'];

    return TrainScheduleItem(
      id: (m['id'] ?? '').toString(),
      trainNumber: (m['train_number'] ?? '').toString(),
      trainName: (m['name'] ?? m['train_name'] ?? '').toString(),
      category: (m['category'] ?? 'Eksekutif').toString(),
      originCode: oCode,
      originName: oName,
      originCity: oCity,
      destCode: dCode,
      destName: dName,
      destCity: dCity,
      origin: originDisplay,
      destination: destDisplay,
      departureTime: (m['departure_time'] ?? '').toString(),
      arrivalTime: (m['arrival_time'] ?? '').toString(),
      duration: (m['duration'] ?? '6j 00m').toString(),
      status: (m['status'] ?? 'Tepat Waktu').toString(),
      capacity: int.tryParse(m['capacity']?.toString() ?? '500') ?? 500,
      bookedSeats: int.tryParse(m['booked_seats']?.toString() ?? '0') ?? 0,
      availableSeats:
          int.tryParse(m['available_seats']?.toString() ?? '50') ?? 50,
      baseFare: parsedBaseFare,
      fare: parsedFare,
      availableClasses:
          parsedClasses.isNotEmpty ? parsedClasses : const ['Eksekutif'],
      createdAt:
          DateTime.tryParse(m['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  TrainScheduleItem copyWith({
    String? trainNumber,
    String? trainName,
    String? category,
    String? originCode,
    String? originName,
    String? originCity,
    String? destCode,
    String? destName,
    String? destCity,
    String? origin,
    String? destination,
    String? departureTime,
    String? arrivalTime,
    String? duration,
    String? status,
    int? capacity,
    int? bookedSeats,
    int? availableSeats,
    int? baseFare,
    double? fare,
    List<String>? availableClasses,
  }) {
    return TrainScheduleItem(
      id: id,
      trainNumber: trainNumber ?? this.trainNumber,
      trainName: trainName ?? this.trainName,
      category: category ?? this.category,
      originCode: originCode ?? this.originCode,
      originName: originName ?? this.originName,
      originCity: originCity ?? this.originCity,
      destCode: destCode ?? this.destCode,
      destName: destName ?? this.destName,
      destCity: destCity ?? this.destCity,
      origin: origin ?? this.origin,
      destination: destination ?? this.destination,
      departureTime: departureTime ?? this.departureTime,
      arrivalTime: arrivalTime ?? this.arrivalTime,
      duration: duration ?? this.duration,
      status: status ?? this.status,
      capacity: capacity ?? this.capacity,
      bookedSeats: bookedSeats ?? this.bookedSeats,
      availableSeats: availableSeats ?? this.availableSeats,
      baseFare: baseFare ?? this.baseFare,
      fare: fare ?? this.fare,
      availableClasses: availableClasses ?? this.availableClasses,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() => SecurityGuard.sanitizePayload({
    'id': id,
    'train_number': trainNumber.trim(),
    'name': trainName.trim(),
    'train_name': trainName.trim(),
    'category': category.trim(),
    'origin': origin.trim(),
    'destination': destination.trim(),
    'origin_code': originCode.trim().toUpperCase(),
    'origin_name': originName.trim(),
    'origin_city': originCity.trim(),
    'dest_code': destCode.trim().toUpperCase(),
    'dest_name': destName.trim(),
    'dest_city': destCity.trim(),
    'departure_time': departureTime.trim(),
    'arrival_time': arrivalTime.trim(),
    'duration': duration.trim(),
    'base_fare': baseFare,
    'fare': fare.round(),
    'status': status.trim(),
    'capacity': capacity,
    'booked_seats': bookedSeats,
    'available_classes': availableClasses,
    'available_seats': availableSeats,
  }, SecurityGuard.trainSchedulesColumns);
}

class _EpochDateTime implements DateTime {
  const _EpochDateTime();

  DateTime get _dt => DateTime.fromMillisecondsSinceEpoch(0);
  @override
  DateTime add(Duration duration) => _dt.add(duration);
  @override
  int compareTo(DateTime other) => _dt.compareTo(other);
  @override
  int get day => _dt.day;
  @override
  Duration difference(DateTime other) => _dt.difference(other);
  @override
  int get hour => _dt.hour;
  @override
  bool isAfter(DateTime other) => _dt.isAfter(other);
  @override
  bool isAtSameMomentAs(DateTime other) => _dt.isAtSameMomentAs(other);
  @override
  bool isBefore(DateTime other) => _dt.isBefore(other);
  @override
  bool get isUtc => _dt.isUtc;
  @override
  int get microsecond => _dt.microsecond;
  @override
  int get microsecondsSinceEpoch => _dt.microsecondsSinceEpoch;
  @override
  int get millisecond => _dt.millisecond;
  @override
  int get millisecondsSinceEpoch => _dt.millisecondsSinceEpoch;
  @override
  int get minute => _dt.minute;
  @override
  int get month => _dt.month;
  @override
  int get second => _dt.second;
  @override
  DateTime subtract(Duration duration) => _dt.subtract(duration);
  @override
  String get timeZoneName => _dt.timeZoneName;
  @override
  Duration get timeZoneOffset => _dt.timeZoneOffset;
  @override
  String toIso8601String() => _dt.toIso8601String();
  @override
  DateTime toLocal() => _dt.toLocal();
  @override
  DateTime toUtc() => _dt.toUtc();
  @override
  int get weekday => _dt.weekday;
  @override
  int get year => _dt.year;
}

/// 6. Pemesanan Tiket -> public.bookings
class BookingTransactionItem {
  final String bookingId;
  final String passengerName;
  final String passengerEmail;
  final String passengerPhone;
  final String passengerNik;
  final String trainNumber;
  final String trainName;
  final String trainClass;
  final String wagonClass;
  final String route;
  final String originCode;
  final String originName;
  final String destCode;
  final String destName;
  final String travelDate;
  final String departureTime;
  final String arrivalTime;
  final String seatNumber;
  final double amount;
  final String status;
  final String paymentMethod;
  final String vaNumber;
  final String? cancelReason;
  final int? refundAmount;
  final DateTime createdAt;

  const BookingTransactionItem({
    required this.bookingId,
    required this.passengerName,
    required this.passengerEmail,
    required this.passengerPhone,
    this.passengerNik = '',
    required this.trainNumber,
    required this.trainName,
    this.trainClass = '',
    required this.wagonClass,
    required this.route,
    this.originCode = '',
    this.originName = '',
    this.destCode = '',
    this.destName = '',
    required this.travelDate,
    required this.departureTime,
    this.arrivalTime = '',
    required this.seatNumber,
    required this.amount,
    required this.status,
    required this.paymentMethod,
    this.vaNumber = '',
    this.cancelReason,
    this.refundAmount,
    required this.createdAt,
  });

  factory BookingTransactionItem.fromMap(Map<String, dynamic> m) {
    final oCode = (m['origin_code'] ?? '').toString();
    final dCode = (m['dest_code'] ?? '').toString();
    final oName = (m['origin_name'] ?? oCode).toString();
    final dName = (m['dest_name'] ?? dCode).toString();
    final rawRoute = (m['route'] ?? '').toString().trim();
    final computedRoute =
        rawRoute.isNotEmpty ? rawRoute : '$oName ($oCode) → $dName ($dCode)';
    final totalAmt =
        double.tryParse(m['total_amount']?.toString() ?? '') ??
        double.tryParse(m['amount']?.toString() ?? '0') ??
        0;

    return BookingTransactionItem(
      bookingId: (m['booking_id'] ?? '').toString(),
      passengerName: (m['passenger_name'] ?? '-').toString(),
      passengerEmail: (m['passenger_email'] ?? '-').toString(),
      passengerPhone: (m['passenger_phone'] ?? '-').toString(),
      passengerNik: (m['passenger_nik'] ?? '-').toString(),
      trainNumber: (m['train_number'] ?? '-').toString(),
      trainName: (m['train_name'] ?? '-').toString(),
      trainClass: (m['train_class'] ?? '').toString(),
      wagonClass: (m['wagon_class'] ?? m['train_class'] ?? 'Eksekutif')
          .toString(),
      route: computedRoute,
      originCode: oCode,
      originName: oName,
      destCode: dCode,
      destName: dName,
      travelDate: (m['travel_date'] ?? '-').toString(),
      departureTime: (m['departure_time'] ?? '-').toString(),
      arrivalTime: (m['arrival_time'] ?? '-').toString(),
      seatNumber: (m['seat_number'] ?? '-').toString(),
      amount: totalAmt,
      status: normalizeBookingStatus((m['status'] ?? 'Sudah Dibayar').toString()),
      paymentMethod: (m['payment_method'] ?? 'QRIS').toString(),
      vaNumber: (m['va_number'] ?? '').toString(),
      cancelReason: m['cancel_reason']?.toString(),
      refundAmount: int.tryParse(m['refund_amount']?.toString() ?? ''),
      createdAt:
          DateTime.tryParse(m['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  static String normalizeBookingStatus(String raw) {
    final upper = raw.trim().toUpperCase();
    if (upper == 'PAID' || upper == 'LUNAS') return 'Sudah Dibayar';
    if (upper == 'PENDING') return 'Menunggu Pembayaran';
    if (upper == 'CANCELLED') return 'Dibatalkan';
    if (upper == 'COMPLETED') return 'Perjalanan Selesai';
    return raw.trim();
  }

  BookingTransactionItem copyWith({
    String? status,
    String? cancelReason,
    int? refundAmount,
  }) => BookingTransactionItem(
    bookingId: bookingId,
    passengerName: passengerName,
    passengerEmail: passengerEmail,
    passengerPhone: passengerPhone,
    passengerNik: passengerNik,
    trainNumber: trainNumber,
    trainName: trainName,
    trainClass: trainClass,
    wagonClass: wagonClass,
    route: route,
    originCode: originCode,
    originName: originName,
    destCode: destCode,
    destName: destName,
    travelDate: travelDate,
    departureTime: departureTime,
    arrivalTime: arrivalTime,
    seatNumber: seatNumber,
    amount: amount,
    status: status ?? this.status,
    paymentMethod: paymentMethod,
    vaNumber: vaNumber,
    cancelReason: cancelReason ?? this.cancelReason,
    refundAmount: refundAmount ?? this.refundAmount,
    createdAt: createdAt,
  );
}

/// 7. Transaksi Pembayaran -> public.payments
class AdminPaymentItem {
  final String paymentId;
  final String bookingId;
  final String? userId;
  final String paymentMethod;
  final String paymentChannel;
  final String referenceNumber;
  final int amount;
  final String status;
  final DateTime paidAt;
  final DateTime createdAt;

  const AdminPaymentItem({
    required this.paymentId,
    required this.bookingId,
    this.userId,
    required this.paymentMethod,
    required this.paymentChannel,
    required this.referenceNumber,
    required this.amount,
    required this.status,
    required this.paidAt,
    required this.createdAt,
  });

  factory AdminPaymentItem.fromMap(Map<String, dynamic> map) {
    return AdminPaymentItem(
      paymentId: (map['payment_id'] ?? map['id'] ?? '').toString(),
      bookingId: (map['booking_id'] ?? '').toString(),
      userId: map['user_id']?.toString(),
      paymentMethod: (map['payment_method'] ?? 'QRIS').toString(),
      paymentChannel: (map['payment_channel'] ?? 'QRIS').toString(),
      referenceNumber: (map['reference_number'] ?? '-').toString(),
      amount: int.tryParse(map['amount']?.toString() ?? '0') ?? 0,
      status: (map['status'] ?? 'Sudah Dibayar').toString(),
      paidAt:
          DateTime.tryParse(map['paid_at']?.toString() ?? '') ?? DateTime.now(),
      createdAt:
          DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

/// 8. Pengguna & Staf -> public.users
class AdminUserAccountItem {
  final String id;
  final String email;
  final String fullName;
  final String phone;
  final String role;
  final bool isActive;
  final int balance;
  final String? nik;
  final String? gender;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? lastLoginAt;

  const AdminUserAccountItem({
    required this.id,
    required this.email,
    required this.fullName,
    required this.phone,
    required this.role,
    required this.isActive,
    required this.balance,
    this.nik,
    this.gender,
    required this.createdAt,
    this.updatedAt,
    this.lastLoginAt,
  });

  bool get isStaffOrAdmin {
    final lower = role.toLowerCase();
    return lower != 'passenger' && lower != 'user' && lower.isNotEmpty;
  }

  factory AdminUserAccountItem.fromMap(Map<String, dynamic> map) {
    return AdminUserAccountItem(
      id: (map['id'] ?? '').toString(),
      email: (map['email'] ?? '').toString(),
      fullName: (map['full_name'] ?? map['name'] ?? 'Pengguna TKA').toString(),
      phone: (map['phone'] ?? '').toString(),
      role: (map['role'] ?? 'PASSENGER').toString(),
      isActive: map['is_active'] is bool ? map['is_active'] as bool : true,
      balance: int.tryParse(map['balance']?.toString() ?? '0') ?? 0,
      nik: map['nik']?.toString(),
      gender: map['gender']?.toString(),
      createdAt:
          DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now(),
      updatedAt:
          map['updated_at'] != null
              ? DateTime.tryParse(map['updated_at'].toString())
              : null,
      lastLoginAt:
          map['last_login_at'] != null
              ? DateTime.tryParse(map['last_login_at'].toString())
              : null,
    );
  }
}

/// 9. Log Audit Admin -> public.admin_audit_logs
class AdminAuditLogItem {
  final String id;
  final String adminEmail;
  final String action;
  final String entityType;
  final String entityId;
  final String entityLabel;
  final DateTime createdAt;

  const AdminAuditLogItem({
    required this.id,
    required this.adminEmail,
    required this.action,
    required this.entityType,
    required this.entityId,
    required this.entityLabel,
    required this.createdAt,
  });

  factory AdminAuditLogItem.fromMap(Map<String, dynamic> map) {
    return AdminAuditLogItem(
      id: (map['id'] ?? '').toString(),
      adminEmail: (map['admin_email'] ?? 'admin@tka.id').toString(),
      action: (map['action'] ?? '').toString(),
      entityType: (map['entity_type'] ?? '').toString(),
      entityId: (map['entity_id'] ?? '').toString(),
      entityLabel: (map['entity_label'] ?? '').toString(),
      createdAt:
          DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

/// Legacy compatibility model
class AdminAccountItem {
  final String id;
  final String email;
  final String fullName;
  final String role;
  final String status;
  final DateTime createdAt;
  final bool isSupabaseSynced;

  const AdminAccountItem({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    required this.status,
    required this.createdAt,
    this.isSupabaseSynced = true,
  });
}

/// ============================================================================
/// CENTRALIZED SUPABASE ADMIN SERVICE (100% Connected to Live PostgreSQL)
/// ============================================================================
class AdminService {
  static bool get _canQuerySupabase => SupabaseService.isInitialized;

  static Future<bool> checkSupabaseStatus() async {
    if (!_canQuerySupabase) return false;
    try {
      await SupabaseService.client.from('stations').select('code').limit(1);
      return true;
    } catch (e) {
      debugPrint('Supabase ping check: $e');
      return false;
    }
  }

  static Future<void> _logAudit({
    required String action,
    required String entityType,
    required String entityId,
    required String entityLabel,
    Map<String, dynamic>? newValue,
  }) async {
    if (!_canQuerySupabase) return;
    try {
      final client = SupabaseService.client;
      final adminEmail =
          (await SessionService.getUserEmail()) ?? 'admin@tka.id';
      final adminId =
          client.auth.currentUser?.id ??
          await SessionService.getUserId() ??
          'adm-occ';
      final payload = SecurityGuard.sanitizePayload({
        'admin_id': adminId,
        'admin_email': adminEmail,
        'action': action,
        'entity_type': entityType,
        'entity_id': entityId,
        'entity_label': entityLabel,
        if (newValue != null) 'new_value': newValue,
        'created_at': DateTime.now().toIso8601String(),
      }, SecurityGuard.adminAuditLogsColumns);
      await client.from('admin_audit_logs').insert(payload);
    } catch (e) {
      debugPrint('Audit log notice: $e');
    }
  }

  static String _explainError(Object e) {
    final raw = e.toString();
    if (raw.contains('23505') || raw.toLowerCase().contains('duplicate')) {
      return 'Data dengan kode/ID tersebut sudah terdaftar di database.';
    }
    if (raw.contains('23503') || raw.toLowerCase().contains('foreign key')) {
      return 'Data ini masih digunakan oleh tabel terkait (relasi database).';
    }
    if (raw.contains('42501') ||
        raw.toLowerCase().contains('row-level security') ||
        raw.toLowerCase().contains('permission denied')) {
      return 'Akses ditolak oleh kebijakan RLS Supabase. Jalankan skrip SQL RLS Admin pada database.';
    }
    return raw.length > 160 ? '${raw.substring(0, 160)}...' : raw;
  }

  // ---------------------------------------------------------------------------
  // 1. DASHBOARD OVERVIEW SNAPSHOT
  // ---------------------------------------------------------------------------
  static Future<AdminDashboardSnapshot> getDashboardSnapshot() async {
    if (!_canQuerySupabase) {
      return AdminDashboardSnapshot(
        metrics: AdminOverviewMetrics(
          totalRevenue: 0,
          paidTransactions: 0,
          totalBookings: 0,
          activeTickets: 0,
          waitingBookings: 0,
          cancelledBookings: 0,
          completedBookings: 0,
          activeTrains: 0,
          totalTrains: 0,
          totalStations: 0,
          totalSchedules: 0,
          occupancyRate: 0,
          registeredUsers: 0,
          syncTime: DateTime.now(),
          isConnected: false,
        ),
        schedules: const [],
        recentBookings: const [],
      );
    }

    try {
      final results = await Future.wait([
        getTrainSchedules(),
        getBookings(limit: 100),
        getPayments(limit: 100),
        getTrains(),
        getStations(),
        getUsers(),
      ]);

      final schedules = results[0] as List<TrainScheduleItem>;
      final bookings = results[1] as List<BookingTransactionItem>;
      final payments = results[2] as List<AdminPaymentItem>;
      final trains = results[3] as List<AdminTrainItem>;
      final stations = results[4] as List<AdminStationItem>;
      final users = results[5] as List<AdminUserAccountItem>;

      int activeTickets = 0;
      int waitingBookings = 0;
      int cancelledBookings = 0;
      int completedBookings = 0;
      double bookingRevenue = 0;

      for (final b in bookings) {
        final s = b.status.toLowerCase();
        if (s == 'sudah dibayar' || s == 'paid' || s == 'lunas') {
          activeTickets++;
          bookingRevenue += b.amount;
        } else if (s == 'perjalanan selesai' || s == 'completed') {
          completedBookings++;
          bookingRevenue += b.amount;
        } else if (s.contains('menunggu') || s == 'pending') {
          waitingBookings++;
        } else if (s.contains('batal') || s == 'cancelled') {
          cancelledBookings++;
        }
      }

      double paymentRevenue = 0;
      int paidTx = 0;
      for (final p in payments) {
        final s = p.status.toLowerCase();
        if (s == 'sudah dibayar' || s == 'paid' || s == 'success' || s == 'lunas') {
          paidTx++;
          paymentRevenue += p.amount;
        }
      }

      final totalRevenue =
          paymentRevenue > 0 ? paymentRevenue : bookingRevenue;

      final totalCap = schedules.fold<int>(0, (s, x) => s + x.capacity);
      final totalBooked = schedules.fold<int>(0, (s, x) => s + x.bookedSeats);
      final totalAvail = schedules.fold<int>(0, (s, x) => s + x.availableSeats);
      final occupancyRate =
          totalCap > 0
              ? (((totalBooked > 0 ? totalBooked : (totalCap - totalAvail)) /
                          totalCap) *
                      100)
                  .clamp(0, 100)
                  .round()
              : 0;

      final activeTrains = trains.where((t) => t.isActive).length;

      return AdminDashboardSnapshot(
        metrics: AdminOverviewMetrics(
          totalRevenue: totalRevenue,
          paidTransactions: paidTx,
          totalBookings: bookings.length,
          activeTickets: activeTickets,
          waitingBookings: waitingBookings,
          cancelledBookings: cancelledBookings,
          completedBookings: completedBookings,
          activeTrains: activeTrains,
          totalTrains: trains.length,
          totalStations: stations.length,
          totalSchedules: schedules.length,
          occupancyRate: occupancyRate,
          registeredUsers: users.length,
          syncTime: DateTime.now(),
          isConnected: true,
        ),
        schedules: schedules,
        recentBookings: bookings.take(10).toList(),
      );
    } catch (e) {
      debugPrint('Dashboard snapshot error: $e');
      return AdminDashboardSnapshot(
        metrics: AdminOverviewMetrics(
          totalRevenue: 0,
          paidTransactions: 0,
          totalBookings: 0,
          activeTickets: 0,
          waitingBookings: 0,
          cancelledBookings: 0,
          completedBookings: 0,
          activeTrains: 0,
          totalTrains: 0,
          totalStations: 0,
          totalSchedules: 0,
          occupancyRate: 0,
          registeredUsers: 0,
          syncTime: DateTime.now(),
          isConnected: false,
        ),
        schedules: const [],
        recentBookings: const [],
      );
    }
  }

  // ---------------------------------------------------------------------------
  // 2. DATA KERETA API -> public.trains
  // ---------------------------------------------------------------------------
  static Future<List<AdminTrainItem>> getTrains({
    String? typeFilter,
    String? searchQuery,
  }) async {
    if (!_canQuerySupabase) return const [];
    try {
      final rows = await SupabaseService.client
          .from('trains')
          .select('*')
          .order('created_at', ascending: false);

      var list =
          (rows as List)
              .map((m) => AdminTrainItem.fromMap(Map<String, dynamic>.from(m)))
              .toList();

      if (typeFilter != null && !typeFilter.startsWith('Semua')) {
        if (typeFilter == 'Nonaktif') {
          list = list.where((t) => !t.isActive).toList();
        } else {
          list =
              list
                  .where(
                    (t) =>
                        t.trainType.toUpperCase() == typeFilter.toUpperCase(),
                  )
                  .toList();
        }
      }

      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        final q = searchQuery.trim().toLowerCase();
        list =
            list
                .where(
                  (t) =>
                      t.trainCode.toLowerCase().contains(q) ||
                      t.trainName.toLowerCase().contains(q) ||
                      t.description.toLowerCase().contains(q),
                )
                .toList();
      }
      return list;
    } catch (e) {
      debugPrint('getTrains error: $e');
      return const [];
    }
  }

  static Future<AdminMutationResult<AdminTrainItem>> createTrain(
    AdminTrainItem item,
  ) async {
    if (!_canQuerySupabase) {
      return const AdminMutationResult(
        success: false,
        message: 'Koneksi Supabase belum aktif.',
      );
    }
    try {
      final res =
          await SupabaseService.client
              .from('trains')
              .insert(item.toInsertMap())
              .select()
              .single();
      final created = AdminTrainItem.fromMap(Map<String, dynamic>.from(res));
      await _logAudit(
        action: 'CREATE_TRAIN',
        entityType: 'trains',
        entityId: created.id,
        entityLabel: '${created.trainCode} - ${created.trainName}',
        newValue: {'train_type': created.trainType, 'is_active': created.isActive},
      );
      return AdminMutationResult(
        success: true,
        message: 'Armada ${created.trainName} berhasil disimpan ke tabel trains.',
        data: created,
      );
    } catch (e) {
      return AdminMutationResult(success: false, message: _explainError(e));
    }
  }

  static Future<AdminMutationResult<AdminTrainItem>> updateTrain(
    AdminTrainItem item,
  ) async {
    if (!_canQuerySupabase) {
      return const AdminMutationResult(
        success: false,
        message: 'Koneksi Supabase belum aktif.',
      );
    }
    try {
      final res =
          await SupabaseService.client
              .from('trains')
              .update(item.toUpdateMap())
              .eq('id', item.id)
              .select();
      if ((res as List).isEmpty) {
        return const AdminMutationResult(
          success: false,
          message:
              'Tidak ada baris diperbarui pada tabel trains (periksa kebijakan RLS).',
        );
      }
      final updated = AdminTrainItem.fromMap(
        Map<String, dynamic>.from(res.first),
      );
      await _logAudit(
        action: 'UPDATE_TRAIN',
        entityType: 'trains',
        entityId: updated.id,
        entityLabel: '${updated.trainCode} - ${updated.trainName}',
        newValue: {'train_type': updated.trainType, 'is_active': updated.isActive},
      );
      return AdminMutationResult(
        success: true,
        message: 'Data kereta ${updated.trainName} berhasil diperbarui di Supabase.',
        data: updated,
      );
    } catch (e) {
      return AdminMutationResult(success: false, message: _explainError(e));
    }
  }

  static Future<AdminMutationResult<void>> deleteTrain(
    String id, {
    String? label,
  }) async {
    if (!_canQuerySupabase) {
      return const AdminMutationResult(
        success: false,
        message: 'Koneksi Supabase belum aktif.',
      );
    }
    try {
      final res =
          await SupabaseService.client
              .from('trains')
              .delete()
              .eq('id', id)
              .select();
      if ((res as List).isEmpty) {
        return const AdminMutationResult(
          success: false,
          message:
              'Penghapusan kereta ditolak atau data tidak ditemukan di tabel trains.',
        );
      }
      await _logAudit(
        action: 'DELETE_TRAIN',
        entityType: 'trains',
        entityId: id,
        entityLabel: label ?? id,
      );
      return const AdminMutationResult(
        success: true,
        message: 'Armada kereta berhasil dihapus dari tabel trains.',
      );
    } catch (e) {
      return AdminMutationResult(success: false, message: _explainError(e));
    }
  }

  // ---------------------------------------------------------------------------
  // 3. DATA STASIUN -> public.stations (Sync with User StationPickerModal)
  // ---------------------------------------------------------------------------
  static Future<List<AdminStationItem>> getStations({
    String? regionFilter,
    String? searchQuery,
  }) async {
    if (!_canQuerySupabase) return const [];
    try {
      final rows = await SupabaseService.client
          .from('stations')
          .select('code, name, city, region, created_at')
          .order('name', ascending: true);

      var list =
          (rows as List)
              .map((m) => AdminStationItem.fromMap(Map<String, dynamic>.from(m)))
              .toList();

      if (regionFilter != null && !regionFilter.startsWith('Semua')) {
        list =
            list
                .where(
                  (s) => s.region.toLowerCase() == regionFilter.toLowerCase(),
                )
                .toList();
      }
      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        final q = searchQuery.trim().toLowerCase();
        list =
            list
                .where(
                  (s) =>
                      s.code.toLowerCase().contains(q) ||
                      s.name.toLowerCase().contains(q) ||
                      s.city.toLowerCase().contains(q) ||
                      s.region.toLowerCase().contains(q),
                )
                .toList();
      }
      return list;
    } catch (e) {
      debugPrint('getStations error: $e');
      return const [];
    }
  }

  static Future<AdminMutationResult<AdminStationItem>> createStation(
    AdminStationItem station,
  ) async {
    if (!_canQuerySupabase) {
      return const AdminMutationResult(
        success: false,
        message: 'Koneksi Supabase belum aktif.',
      );
    }
    try {
      final res =
          await SupabaseService.client
              .from('stations')
              .insert(station.toSupabaseMap())
              .select()
              .single();
      final created = AdminStationItem.fromMap(Map<String, dynamic>.from(res));
      UserDatabaseService.invalidateStationsCache();
      await _logAudit(
        action: 'CREATE_STATION',
        entityType: 'stations',
        entityId: created.code,
        entityLabel: '${created.name} (${created.code})',
        newValue: {'city': created.city, 'region': created.region},
      );
      return AdminMutationResult(
        success: true,
        message:
            'Stasiun ${created.name} (${created.code}) berhasil ditambahkan ke tabel stations dan sinkron ke menu User.',
        data: created,
      );
    } catch (e) {
      return AdminMutationResult(success: false, message: _explainError(e));
    }
  }

  static Future<AdminMutationResult<AdminStationItem>> updateStation(
    AdminStationItem station,
  ) async {
    if (!_canQuerySupabase) {
      return const AdminMutationResult(
        success: false,
        message: 'Koneksi Supabase belum aktif.',
      );
    }
    try {
      final payload = SecurityGuard.sanitizePayload({
        'name': station.name.trim(),
        'city': station.city.trim(),
        'region': station.region.trim(),
      }, SecurityGuard.stationsColumns);

      final res =
          await SupabaseService.client
              .from('stations')
              .update(payload)
              .eq('code', station.code.trim().toUpperCase())
              .select();
      if ((res as List).isEmpty) {
        return const AdminMutationResult(
          success: false,
          message: 'Gagal memperbarui stasiun (data tidak ditemukan / RLS).',
        );
      }
      final updated = AdminStationItem.fromMap(
        Map<String, dynamic>.from(res.first),
      );
      UserDatabaseService.invalidateStationsCache();
      await _logAudit(
        action: 'UPDATE_STATION',
        entityType: 'stations',
        entityId: updated.code,
        entityLabel: '${updated.name} (${updated.code})',
        newValue: {'city': updated.city, 'region': updated.region},
      );
      return AdminMutationResult(
        success: true,
        message:
            'Stasiun ${updated.name} (${updated.code}) diperbarui di Supabase.',
        data: updated,
      );
    } catch (e) {
      return AdminMutationResult(success: false, message: _explainError(e));
    }
  }

  static Future<AdminMutationResult<void>> deleteStation(String code) async {
    if (!_canQuerySupabase) {
      return const AdminMutationResult(
        success: false,
        message: 'Koneksi Supabase belum aktif.',
      );
    }
    try {
      final cleanCode = code.trim().toUpperCase();
      final res =
          await SupabaseService.client
              .from('stations')
              .delete()
              .eq('code', cleanCode)
              .select();
      if ((res as List).isEmpty) {
        return const AdminMutationResult(
          success: false,
          message: 'Stasiun gagal dihapus (tidak ditemukan / diblokir RLS).',
        );
      }
      UserDatabaseService.invalidateStationsCache();
      await _logAudit(
        action: 'DELETE_STATION',
        entityType: 'stations',
        entityId: cleanCode,
        entityLabel: cleanCode,
      );
      return AdminMutationResult(
        success: true,
        message: 'Stasiun $cleanCode berhasil dihapus dari tabel stations.',
      );
    } catch (e) {
      return AdminMutationResult(success: false, message: _explainError(e));
    }
  }

  // ---------------------------------------------------------------------------
  // 4. DATA RUTE & KORIDOR (derived from train_schedules + stations)
  // ---------------------------------------------------------------------------
  static Future<List<AdminRouteCorridorItem>> getRouteCorridors({
    String? regionFilter,
    String? searchQuery,
  }) async {
    if (!_canQuerySupabase) return const [];
    try {
      final results = await Future.wait([
        getTrainSchedules(),
        getStations(),
      ]);
      final schedules = results[0] as List<TrainScheduleItem>;
      final stations = results[1] as List<AdminStationItem>;
      final stationMap = {for (final s in stations) s.code: s};

      final Map<String, List<TrainScheduleItem>> grouped = {};
      for (final s in schedules) {
        final key = '${s.originCode}->${s.destCode}';
        grouped.putIfAbsent(key, () => []).add(s);
      }

      var corridors = <AdminRouteCorridorItem>[];
      grouped.forEach((key, list) {
        final first = list.first;
        final originSt = stationMap[first.originCode];
        final destSt = stationMap[first.destCode];
        final region =
            originSt?.region ?? destSt?.region ?? 'Jawa';

        final fares = list.map((e) => e.baseFare).toList()..sort();
        final trainNames = list.map((e) => e.trainName).toSet().toList();
        final scheduleIds = list.map((e) => e.id).toList();

        corridors.add(
          AdminRouteCorridorItem(
            corridorKey: key,
            originCode: first.originCode,
            originName: originSt?.name ?? first.originName,
            originCity: originSt?.city ?? first.originCity,
            destCode: first.destCode,
            destName: destSt?.name ?? first.destName,
            destCity: destSt?.city ?? first.destCity,
            region: region,
            duration: first.duration,
            minFare: fares.first,
            maxFare: fares.last,
            tripsCount: list.length,
            trainNames: trainNames,
            scheduleIds: scheduleIds,
          ),
        );
      });

      if (regionFilter != null && !regionFilter.startsWith('Semua')) {
        corridors =
            corridors
                .where(
                  (r) => r.region.toLowerCase() == regionFilter.toLowerCase(),
                )
                .toList();
      }
      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        final q = searchQuery.trim().toLowerCase();
        corridors =
            corridors
                .where(
                  (r) =>
                      r.originCode.toLowerCase().contains(q) ||
                      r.originName.toLowerCase().contains(q) ||
                      r.destCode.toLowerCase().contains(q) ||
                      r.destName.toLowerCase().contains(q) ||
                      r.region.toLowerCase().contains(q) ||
                      r.trainNames.any((n) => n.toLowerCase().contains(q)),
                )
                .toList();
      }
      return corridors;
    } catch (e) {
      debugPrint('getRouteCorridors error: $e');
      return const [];
    }
  }

  // ---------------------------------------------------------------------------
  // 5. JADWAL PERJALANAN & TARIF -> public.train_schedules
  // ---------------------------------------------------------------------------
  static Future<List<TrainScheduleItem>> getTrainSchedules({
    String? statusFilter,
    String? searchQuery,
  }) async {
    if (!_canQuerySupabase) return const [];
    try {
      final res = await SupabaseService.client
          .from('train_schedules')
          .select('*')
          .order('departure_time', ascending: true);

      var list =
          (res as List)
              .map((m) => TrainScheduleItem.fromMap(Map<String, dynamic>.from(m)))
              .toList();

      if (statusFilter != null && !statusFilter.startsWith('Semua')) {
        list =
            list
                .where(
                  (s) => s.status.toLowerCase() == statusFilter.toLowerCase(),
                )
                .toList();
      }
      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        final q = searchQuery.trim().toLowerCase();
        list =
            list
                .where(
                  (s) =>
                      s.trainNumber.toLowerCase().contains(q) ||
                      s.trainName.toLowerCase().contains(q) ||
                      s.origin.toLowerCase().contains(q) ||
                      s.destination.toLowerCase().contains(q) ||
                      s.originCode.toLowerCase().contains(q) ||
                      s.destCode.toLowerCase().contains(q),
                )
                .toList();
      }
      return list;
    } catch (e) {
      debugPrint('getTrainSchedules error: $e');
      return const [];
    }
  }

  static Future<AdminMutationResult<TrainScheduleItem>> createTrainSchedule(
    TrainScheduleItem item,
  ) async {
    if (!_canQuerySupabase) {
      return const AdminMutationResult(
        success: false,
        message: 'Koneksi Supabase belum aktif.',
      );
    }
    try {
      final res =
          await SupabaseService.client
              .from('train_schedules')
              .insert(item.toMap())
              .select()
              .single();
      final created = TrainScheduleItem.fromMap(Map<String, dynamic>.from(res));
      UserDatabaseService.invalidateSchedulesCache();
      await _logAudit(
        action: 'CREATE_SCHEDULE',
        entityType: 'train_schedules',
        entityId: created.id,
        entityLabel:
            '${created.trainNumber} ${created.trainName} (${created.originCode}->${created.destCode})',
        newValue: {'fare': created.baseFare, 'status': created.status},
      );
      return AdminMutationResult(
        success: true,
        message:
            'Jadwal ${created.trainName} (${created.originCode} → ${created.destCode}) berhasil masuk ke tabel train_schedules!',
        data: created,
      );
    } catch (e) {
      return AdminMutationResult(success: false, message: _explainError(e));
    }
  }

  static Future<AdminMutationResult<TrainScheduleItem>> updateTrainSchedule(
    TrainScheduleItem item,
  ) async {
    if (!_canQuerySupabase) {
      return const AdminMutationResult(
        success: false,
        message: 'Koneksi Supabase belum aktif.',
      );
    }
    try {
      final payload = item.toMap()..remove('id');
      final res =
          await SupabaseService.client
              .from('train_schedules')
              .update(payload)
              .eq('id', item.id)
              .select();
      if ((res as List).isEmpty) {
        return const AdminMutationResult(
          success: false,
          message: 'Jadwal tidak ditemukan atau diblokir kebijakan RLS.',
        );
      }
      final updated = TrainScheduleItem.fromMap(
        Map<String, dynamic>.from(res.first),
      );
      UserDatabaseService.invalidateSchedulesCache();
      await _logAudit(
        action: 'UPDATE_SCHEDULE',
        entityType: 'train_schedules',
        entityId: updated.id,
        entityLabel: '${updated.trainNumber} ${updated.trainName}',
        newValue: {
          'status': updated.status,
          'base_fare': updated.baseFare,
          'available_seats': updated.availableSeats,
        },
      );
      return AdminMutationResult(
        success: true,
        message: 'Jadwal ${updated.trainName} berhasil diperbarui di Supabase.',
        data: updated,
      );
    } catch (e) {
      return AdminMutationResult(success: false, message: _explainError(e));
    }
  }

  static Future<AdminMutationResult<void>> updateScheduleStatus({
    required String id,
    required String newStatus,
  }) async {
    if (!_canQuerySupabase) {
      return const AdminMutationResult(
        success: false,
        message: 'Koneksi Supabase belum aktif.',
      );
    }
    try {
      final res =
          await SupabaseService.client
              .from('train_schedules')
              .update({'status': newStatus})
              .eq('id', id)
              .select();
      if ((res as List).isEmpty) {
        return const AdminMutationResult(
          success: false,
          message: 'Gagal memperbarui status jadwal di Supabase.',
        );
      }
      UserDatabaseService.invalidateSchedulesCache();
      await _logAudit(
        action: 'UPDATE_SCHEDULE_STATUS',
        entityType: 'train_schedules',
        entityId: id,
        entityLabel: id,
        newValue: {'status': newStatus},
      );
      return AdminMutationResult(
        success: true,
        message: 'Status jadwal $id diubah menjadi "$newStatus".',
      );
    } catch (e) {
      return AdminMutationResult(success: false, message: _explainError(e));
    }
  }

  static Future<AdminMutationResult<void>> updateScheduleTariffAndClasses({
    required String id,
    required int newFare,
    required List<String> availableClasses,
    String? category,
  }) async {
    if (!_canQuerySupabase) {
      return const AdminMutationResult(
        success: false,
        message: 'Koneksi Supabase belum aktif.',
      );
    }
    try {
      final updates = <String, dynamic>{
        'base_fare': newFare,
        'fare': newFare,
        'available_classes': availableClasses,
        if (category != null && category.isNotEmpty) 'category': category,
      };
      final res =
          await SupabaseService.client
              .from('train_schedules')
              .update(updates)
              .eq('id', id)
              .select();
      if ((res as List).isEmpty) {
        return const AdminMutationResult(
          success: false,
          message: 'Gagal memperbarui tarif pada tabel train_schedules.',
        );
      }
      UserDatabaseService.invalidateSchedulesCache();
      await _logAudit(
        action: 'UPDATE_TARIFF_CLASS',
        entityType: 'train_schedules',
        entityId: id,
        entityLabel: id,
        newValue: updates,
      );
      return const AdminMutationResult(
        success: true,
        message:
            'Tarif & kelas berhasil disimpan ke train_schedules dan langsung aktif di halaman User.',
      );
    } catch (e) {
      return AdminMutationResult(success: false, message: _explainError(e));
    }
  }

  static Future<AdminMutationResult<void>> deleteTrainSchedule({
    required String id,
  }) async {
    if (!_canQuerySupabase) {
      return const AdminMutationResult(
        success: false,
        message: 'Koneksi Supabase belum aktif.',
      );
    }
    try {
      final res =
          await SupabaseService.client
              .from('train_schedules')
              .delete()
              .eq('id', id)
              .select();
      if ((res as List).isEmpty) {
        return const AdminMutationResult(
          success: false,
          message: 'Jadwal tidak ditemukan atau gagal dihapus dari Supabase.',
        );
      }
      UserDatabaseService.invalidateSchedulesCache();
      await _logAudit(
        action: 'DELETE_SCHEDULE',
        entityType: 'train_schedules',
        entityId: id,
        entityLabel: id,
      );
      return const AdminMutationResult(
        success: true,
        message: 'Jadwal berhasil dihapus dari tabel train_schedules.',
      );
    } catch (e) {
      return AdminMutationResult(success: false, message: _explainError(e));
    }
  }

  // ---------------------------------------------------------------------------
  // 6. MANAJEMEN PEMESANAN -> public.bookings (+ cancellations & payments)
  // ---------------------------------------------------------------------------
  static Future<List<BookingTransactionItem>> getBookings({
    String? searchQuery,
    String? statusFilter,
    int limit = 150,
  }) async {
    if (!_canQuerySupabase) return const [];
    try {
      final res = await SupabaseService.client
          .from('bookings')
          .select('*')
          .order('created_at', ascending: false)
          .limit(limit);

      var list =
          (res as List)
              .map(
                (m) => BookingTransactionItem.fromMap(
                  Map<String, dynamic>.from(m),
                ),
              )
              .toList();

      if (statusFilter != null && !statusFilter.startsWith('Semua')) {
        list =
            list.where((b) {
              final s = b.status.toLowerCase();
              final f = statusFilter.toLowerCase();
              if (f.contains('menunggu')) return s.contains('menunggu') || s == 'pending';
              if (f.contains('dibayar')) return s == 'sudah dibayar' || s == 'paid' || s == 'lunas';
              if (f.contains('selesai')) return s == 'perjalanan selesai' || s == 'completed';
              if (f.contains('batal') || f.contains('refund')) return s.contains('batal') || s == 'cancelled';
              if (f.contains('kedaluwarsa')) return s.contains('kedaluwarsa') || s == 'expired';
              return s == f;
            }).toList();
      }

      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        final q = searchQuery.trim().toLowerCase();
        list =
            list
                .where(
                  (b) =>
                      b.bookingId.toLowerCase().contains(q) ||
                      b.passengerName.toLowerCase().contains(q) ||
                      b.passengerEmail.toLowerCase().contains(q) ||
                      b.trainName.toLowerCase().contains(q) ||
                      b.trainNumber.toLowerCase().contains(q) ||
                      b.route.toLowerCase().contains(q),
                )
                .toList();
      }
      return list;
    } catch (e) {
      debugPrint('getBookings error: $e');
      return const [];
    }
  }

  static Future<AdminMutationResult<BookingTransactionItem>>
  createManualBooking({
    required String passengerName,
    required String passengerEmail,
    required String passengerPhone,
    required String passengerNik,
    required TrainScheduleItem schedule,
    required String wagonClass,
    required String seatNumber,
    required String travelDate,
    required int totalAmount,
    required String status,
    required String paymentMethod,
  }) async {
    if (!_canQuerySupabase) {
      return const AdminMutationResult(
        success: false,
        message: 'Koneksi Supabase belum aktif.',
      );
    }
    try {
      final bookingId =
          'TKA-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
      final vaNumber =
          'ADM-${DateTime.now().millisecondsSinceEpoch.toString().substring(4)}';
      final payload = SecurityGuard.sanitizePayload({
        'booking_id': bookingId,
        'passenger_name': passengerName.trim(),
        'passenger_email': passengerEmail.trim().toLowerCase(),
        'passenger_phone': passengerPhone.trim(),
        'passenger_nik': passengerNik.trim(),
        'train_number': schedule.trainNumber,
        'train_name': schedule.trainName,
        'train_class': '$wagonClass • Kursi $seatNumber',
        'wagon_class': wagonClass,
        'route': '${schedule.originCode} -> ${schedule.destCode}',
        'origin_code': schedule.originCode,
        'origin_name': schedule.originName,
        'origin_city': schedule.originCity,
        'dest_code': schedule.destCode,
        'dest_name': schedule.destName,
        'dest_city': schedule.destCity,
        'travel_date': travelDate,
        'departure_time': schedule.departureTime,
        'arrival_time': schedule.arrivalTime,
        'seat_number': seatNumber.trim(),
        'amount': totalAmount,
        'total_amount': totalAmount,
        'status': status,
        'payment_method': paymentMethod,
        'va_number': vaNumber,
        'created_at': DateTime.now().toIso8601String(),
      }, SecurityGuard.bookingsColumns);

      final res =
          await SupabaseService.client
              .from('bookings')
              .insert(payload)
              .select()
              .single();

      if (status == 'Sudah Dibayar') {
        await UserDatabaseService.recordPaymentInSupabase(
          bookingId: bookingId,
          paymentMethod: paymentMethod,
          referenceNumber: vaNumber,
          amount: totalAmount,
          status: 'Sudah Dibayar',
        );
      }

      UserDatabaseService.invalidateBookingsCache();
      final created = BookingTransactionItem.fromMap(
        Map<String, dynamic>.from(res),
      );
      await _logAudit(
        action: 'CREATE_BOOKING_ADMIN',
        entityType: 'bookings',
        entityId: created.bookingId,
        entityLabel: '${created.bookingId} - ${created.passengerName}',
        newValue: {'status': status, 'amount': totalAmount},
      );
      return AdminMutationResult(
        success: true,
        message: 'Pemesanan $bookingId berhasil dibuat di tabel bookings.',
        data: created,
      );
    } catch (e) {
      return AdminMutationResult(success: false, message: _explainError(e));
    }
  }

  static Future<AdminMutationResult<void>> updateBookingStatus({
    required String bookingId,
    required String newStatus,
    String? cancelReason,
    int? refundAmount,
  }) async {
    if (!_canQuerySupabase) {
      return const AdminMutationResult(
        success: false,
        message: 'Koneksi Supabase belum aktif.',
      );
    }
    try {
      final updates = <String, dynamic>{
        'status': newStatus,
        if (cancelReason != null) 'cancel_reason': cancelReason,
        if (refundAmount != null) 'refund_amount': refundAmount,
      };
      final res =
          await SupabaseService.client
              .from('bookings')
              .update(updates)
              .eq('booking_id', bookingId)
              .select();
      if ((res as List).isEmpty) {
        return const AdminMutationResult(
          success: false,
          message: 'Data pemesanan tidak ditemukan di Supabase.',
        );
      }

      final row = Map<String, dynamic>.from(res.first);
      if (newStatus == 'Sudah Dibayar') {
        final payExisting = await SupabaseService.client
            .from('payments')
            .select('payment_id')
            .eq('booking_id', bookingId)
            .limit(1);
        if ((payExisting as List).isEmpty) {
          await UserDatabaseService.recordPaymentInSupabase(
            bookingId: bookingId,
            paymentMethod: (row['payment_method'] ?? 'Loket Admin').toString(),
            referenceNumber: (row['va_number'] ?? 'ADM-$bookingId').toString(),
            amount:
                int.tryParse(row['total_amount']?.toString() ?? '0') ?? 0,
            status: 'Sudah Dibayar',
          );
        } else {
          await SupabaseService.client
              .from('payments')
              .update({'status': 'Sudah Dibayar'})
              .eq('booking_id', bookingId);
        }
      } else if (newStatus == 'Dibatalkan') {
        try {
          await SupabaseService.client.from('cancellations').insert({
            'booking_id': bookingId,
            'reason': cancelReason ?? 'Dibatalkan oleh Admin OCC',
            'refund_amount': refundAmount ?? 0,
            'status': 'Dibatalkan',
            'created_at': DateTime.now().toIso8601String(),
          });
        } catch (e) {
          debugPrint('Cancellations insert notice: $e');
        }
      }

      UserDatabaseService.invalidateBookingsCache();
      await _logAudit(
        action: 'UPDATE_BOOKING_STATUS',
        entityType: 'bookings',
        entityId: bookingId,
        entityLabel: bookingId,
        newValue: {'status': newStatus},
      );
      return AdminMutationResult(
        success: true,
        message: 'Status pemesanan $bookingId diubah menjadi "$newStatus".',
      );
    } catch (e) {
      return AdminMutationResult(success: false, message: _explainError(e));
    }
  }

  static Future<AdminMutationResult<void>> deleteBooking({
    required String bookingId,
  }) async {
    if (!_canQuerySupabase) {
      return const AdminMutationResult(
        success: false,
        message: 'Koneksi Supabase belum aktif.',
      );
    }
    try {
      final res =
          await SupabaseService.client
              .from('bookings')
              .delete()
              .eq('booking_id', bookingId)
              .select();
      if ((res as List).isEmpty) {
        return const AdminMutationResult(
          success: false,
          message: 'Gagal menghapus pemesanan dari tabel bookings.',
        );
      }
      UserDatabaseService.invalidateBookingsCache();
      await _logAudit(
        action: 'DELETE_BOOKING',
        entityType: 'bookings',
        entityId: bookingId,
        entityLabel: bookingId,
      );
      return AdminMutationResult(
        success: true,
        message: 'Pemesanan $bookingId berhasil dihapus dari database.',
      );
    } catch (e) {
      return AdminMutationResult(success: false, message: _explainError(e));
    }
  }

  /// Quick action: Validasi Boarding Pass & tandai Perjalanan Selesai
  static Future<AdminMutationResult<BookingTransactionItem>>
  verifyAndCompleteBoarding(String bookingCode) async {
    if (!_canQuerySupabase) {
      return const AdminMutationResult(
        success: false,
        message: 'Koneksi Supabase belum aktif.',
      );
    }
    final cleanCode = bookingCode.trim().toUpperCase();
    try {
      final found =
          await SupabaseService.client
              .from('bookings')
              .select('*')
              .eq('booking_id', cleanCode)
              .maybeSingle();
      if (found == null) {
        return AdminMutationResult(
          success: false,
          message: 'Kode booking "$cleanCode" tidak ditemukan di database.',
        );
      }
      final booking = BookingTransactionItem.fromMap(
        Map<String, dynamic>.from(found),
      );
      if (booking.status == 'Dibatalkan' || booking.status == 'Kedaluwarsa') {
        return AdminMutationResult(
          success: false,
          message:
              'Tiket $cleanCode berstatus "${booking.status}" dan tidak valid untuk boarding.',
          data: booking,
        );
      }
      if (booking.status == 'Menunggu Pembayaran') {
        return AdminMutationResult(
          success: false,
          message:
              'Tiket $cleanCode belum dibayar (Menunggu Pembayaran).',
          data: booking,
        );
      }

      await updateBookingStatus(
        bookingId: cleanCode,
        newStatus: 'Perjalanan Selesai',
      );
      return AdminMutationResult(
        success: true,
        message:
            'Boarding pass $cleanCode (${booking.passengerName}) tervalidasi! Status berubah menjadi "Perjalanan Selesai".',
        data: booking.copyWith(status: 'Perjalanan Selesai'),
      );
    } catch (e) {
      return AdminMutationResult(success: false, message: _explainError(e));
    }
  }

  // ---------------------------------------------------------------------------
  // 7. MANAJEMEN PEMBAYARAN -> public.payments
  // ---------------------------------------------------------------------------
  static Future<List<AdminPaymentItem>> getPayments({
    String? searchQuery,
    String? statusFilter,
    int limit = 150,
  }) async {
    if (!_canQuerySupabase) return const [];
    try {
      final res = await SupabaseService.client
          .from('payments')
          .select('*')
          .order('created_at', ascending: false)
          .limit(limit);

      var list =
          (res as List)
              .map((m) => AdminPaymentItem.fromMap(Map<String, dynamic>.from(m)))
              .toList();

      if (statusFilter != null && !statusFilter.startsWith('Semua')) {
        list =
            list.where((p) {
              final s = p.status.toLowerCase();
              final f = statusFilter.toLowerCase();
              if (f.contains('berhasil') || f.contains('sudah')) {
                return s == 'sudah dibayar' || s == 'paid' || s == 'success' || s == 'lunas';
              }
              if (f.contains('menunggu')) return s.contains('menunggu') || s == 'pending';
              if (f.contains('gagal')) return s.contains('gagal') || s == 'failed' || s.contains('kedaluwarsa');
              if (f.contains('refund')) return s.contains('refund') || s.contains('batal');
              return s == f;
            }).toList();
      }

      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        final q = searchQuery.trim().toLowerCase();
        list =
            list
                .where(
                  (p) =>
                      p.paymentId.toLowerCase().contains(q) ||
                      p.bookingId.toLowerCase().contains(q) ||
                      p.paymentMethod.toLowerCase().contains(q) ||
                      p.referenceNumber.toLowerCase().contains(q),
                )
                .toList();
      }
      return list;
    } catch (e) {
      debugPrint('getPayments error: $e');
      return const [];
    }
  }

  static Future<AdminMutationResult<void>> updatePaymentStatus({
    required String paymentId,
    required String newStatus,
    String? bookingId,
  }) async {
    if (!_canQuerySupabase) {
      return const AdminMutationResult(
        success: false,
        message: 'Koneksi Supabase belum aktif.',
      );
    }
    try {
      final res =
          await SupabaseService.client
              .from('payments')
              .update({'status': newStatus})
              .eq('payment_id', paymentId)
              .select();
      if ((res as List).isEmpty) {
        return const AdminMutationResult(
          success: false,
          message: 'Transaksi pembayaran tidak ditemukan di tabel payments.',
        );
      }

      // Sinkronkan status booking terkait
      final linkedBookingId =
          bookingId ??
          (res.first as Map)['booking_id']?.toString();
      if (linkedBookingId != null && linkedBookingId.isNotEmpty) {
        String mappedBookingStatus = newStatus;
        if (newStatus == 'Gagal') mappedBookingStatus = 'Dibatalkan';
        if (newStatus == 'Refund') mappedBookingStatus = 'Dibatalkan';
        try {
          await SupabaseService.client
              .from('bookings')
              .update({'status': mappedBookingStatus})
              .eq('booking_id', linkedBookingId);
          UserDatabaseService.invalidateBookingsCache();
        } catch (_) {}
      }

      await _logAudit(
        action: 'UPDATE_PAYMENT_STATUS',
        entityType: 'payments',
        entityId: paymentId,
        entityLabel: paymentId,
        newValue: {'status': newStatus},
      );
      return AdminMutationResult(
        success: true,
        message: 'Status pembayaran $paymentId diperbarui menjadi "$newStatus".',
      );
    } catch (e) {
      return AdminMutationResult(success: false, message: _explainError(e));
    }
  }

  static Future<AdminMutationResult<void>> createManualPayment({
    required String bookingId,
    required String paymentMethod,
    required String paymentChannel,
    required String referenceNumber,
    required int amount,
    required String status,
  }) async {
    if (!_canQuerySupabase) {
      return const AdminMutationResult(
        success: false,
        message: 'Koneksi Supabase belum aktif.',
      );
    }
    try {
      final paymentId =
          'PAY-${DateTime.now().millisecondsSinceEpoch.toString().substring(4)}';
      final payload = SecurityGuard.sanitizePayload({
        'payment_id': paymentId,
        'booking_id': bookingId.trim(),
        'payment_method': paymentMethod.trim(),
        'payment_channel': paymentChannel.trim(),
        'reference_number': referenceNumber.trim(),
        'amount': amount,
        'status': status,
        'paid_at': DateTime.now().toIso8601String(),
        'created_at': DateTime.now().toIso8601String(),
      }, SecurityGuard.paymentsColumns);

      await SupabaseService.client.from('payments').insert(payload);

      if (status == 'Sudah Dibayar') {
        try {
          await SupabaseService.client
              .from('bookings')
              .update({'status': 'Sudah Dibayar', 'payment_method': paymentMethod})
              .eq('booking_id', bookingId.trim());
          UserDatabaseService.invalidateBookingsCache();
        } catch (_) {}
      }

      await _logAudit(
        action: 'CREATE_PAYMENT_ADMIN',
        entityType: 'payments',
        entityId: paymentId,
        entityLabel: '$paymentId ($bookingId)',
        newValue: {'amount': amount, 'status': status},
      );
      return AdminMutationResult(
        success: true,
        message: 'Pembayaran $paymentId berhasil dicatat ke tabel payments.',
      );
    } catch (e) {
      return AdminMutationResult(success: false, message: _explainError(e));
    }
  }

  static Future<AdminMutationResult<void>> deletePayment(
    String paymentId,
  ) async {
    if (!_canQuerySupabase) {
      return const AdminMutationResult(
        success: false,
        message: 'Koneksi Supabase belum aktif.',
      );
    }
    try {
      final res =
          await SupabaseService.client
              .from('payments')
              .delete()
              .eq('payment_id', paymentId)
              .select();
      if ((res as List).isEmpty) {
        return const AdminMutationResult(
          success: false,
          message: 'Data pembayaran tidak ditemukan atau diblokir RLS.',
        );
      }
      await _logAudit(
        action: 'DELETE_PAYMENT',
        entityType: 'payments',
        entityId: paymentId,
        entityLabel: paymentId,
      );
      return AdminMutationResult(
        success: true,
        message: 'Mutasi pembayaran $paymentId berhasil dihapus.',
      );
    } catch (e) {
      return AdminMutationResult(success: false, message: _explainError(e));
    }
  }

  // ---------------------------------------------------------------------------
  // 8. MANAJEMEN PENGGUNA & STAF -> public.users
  // ---------------------------------------------------------------------------
  static Future<List<AdminUserAccountItem>> getUsers({
    String? searchQuery,
    String? roleFilter,
  }) async {
    if (!_canQuerySupabase) return const [];
    try {
      final res = await SupabaseService.client
          .from('users')
          .select(
            'id, full_name, email, phone, role, is_active, balance, nik, gender, created_at, updated_at, last_login_at',
          )
          .order('created_at', ascending: false);

      var list =
          (res as List)
              .map(
                (m) =>
                    AdminUserAccountItem.fromMap(Map<String, dynamic>.from(m)),
              )
              .toList();

      if (roleFilter != null && !roleFilter.startsWith('Semua')) {
        if (roleFilter == 'Penumpang') {
          list = list.where((u) => !u.isStaffOrAdmin).toList();
        } else if (roleFilter == 'Admin & Staf') {
          list = list.where((u) => u.isStaffOrAdmin).toList();
        } else if (roleFilter == 'Nonaktif') {
          list = list.where((u) => !u.isActive).toList();
        } else {
          list =
              list
                  .where(
                    (u) => u.role.toLowerCase().contains(
                      roleFilter.toLowerCase(),
                    ),
                  )
                  .toList();
        }
      }

      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        final q = searchQuery.trim().toLowerCase();
        list =
            list
                .where(
                  (u) =>
                      u.fullName.toLowerCase().contains(q) ||
                      u.email.toLowerCase().contains(q) ||
                      u.phone.toLowerCase().contains(q) ||
                      u.role.toLowerCase().contains(q),
                )
                .toList();
      }
      return list;
    } catch (e) {
      debugPrint('getUsers error: $e');
      return const [];
    }
  }

  static Future<AdminMutationResult<AdminUserAccountItem>> createUserAccount({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required String role,
  }) async {
    if (!_canQuerySupabase) {
      return const AdminMutationResult(
        success: false,
        message: 'Koneksi Supabase belum aktif.',
      );
    }
    final cleanEmail = SecurityGuard.sanitizeEmail(email);
    final cleanName = SecurityGuard.sanitizeText(fullName, maxLength: 120);
    final cleanPhone = SecurityGuard.sanitizePhone(phone);

    if (cleanEmail.isEmpty) {
      return const AdminMutationResult(
        success: false,
        message: 'Format email tidak valid.',
      );
    }

    try {
      final client = SupabaseService.client;
      String? newUserId;
      try {
        final authRes = await client.auth.signUp(
          email: cleanEmail,
          password: password,
          data: {
            'full_name': cleanName,
            'phone': cleanPhone,
            'role': role,
          },
        );
        newUserId = authRes.user?.id;
      } catch (authErr) {
        debugPrint('Auth signUp admin create user notice: $authErr');
      }

      final payload = SecurityGuard.sanitizePayload({
        if (SecurityGuard.isValidUuid(newUserId)) 'id': newUserId!,
        'email': cleanEmail,
        'full_name': cleanName,
        'phone': cleanPhone,
        'role': role,
        'is_active': true,
        'balance': 0,
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      }, SecurityGuard.usersExtendedColumns);

      final res =
          await client.from('users').upsert(payload).select().single();
      final created = AdminUserAccountItem.fromMap(
        Map<String, dynamic>.from(res),
      );
      await _logAudit(
        action: 'CREATE_USER',
        entityType: 'users',
        entityId: created.id,
        entityLabel: '${created.fullName} (${created.email})',
        newValue: {'role': created.role},
      );
      return AdminMutationResult(
        success: true,
        message: 'Akun ${created.fullName} berhasil disimpan ke tabel users.',
        data: created,
      );
    } catch (e) {
      return AdminMutationResult(success: false, message: _explainError(e));
    }
  }

  static Future<AdminMutationResult<AdminUserAccountItem>> updateUserAccount({
    required String id,
    String? fullName,
    String? phone,
    String? role,
    bool? isActive,
    int? balance,
  }) async {
    if (!_canQuerySupabase) {
      return const AdminMutationResult(
        success: false,
        message: 'Koneksi Supabase belum aktif.',
      );
    }
    try {
      final updates = SecurityGuard.sanitizePayload({
        if (fullName != null) 'full_name': fullName.trim(),
        if (phone != null) 'phone': phone.trim(),
        if (role != null) 'role': role.trim(),
        if (isActive != null) 'is_active': isActive,
        if (balance != null) 'balance': balance,
        'updated_at': DateTime.now().toIso8601String(),
      }, SecurityGuard.usersExtendedColumns);

      final res =
          await SupabaseService.client
              .from('users')
              .update(updates)
              .eq('id', id)
              .select();
      if ((res as List).isEmpty) {
        return const AdminMutationResult(
          success: false,
          message:
              'Update tabel users ditolak oleh RLS (auth.uid() != id). Jalankan supabase_admin_sync.sql di SQL Editor Supabase.',
        );
      }
      final updated = AdminUserAccountItem.fromMap(
        Map<String, dynamic>.from(res.first),
      );
      await _logAudit(
        action: 'UPDATE_USER',
        entityType: 'users',
        entityId: updated.id,
        entityLabel: updated.email,
        newValue: updates,
      );
      return AdminMutationResult(
        success: true,
        message: 'Data akun ${updated.fullName} berhasil diperbarui di Supabase.',
        data: updated,
      );
    } catch (e) {
      return AdminMutationResult(success: false, message: _explainError(e));
    }
  }

  static Future<AdminMutationResult<void>> deleteUserAccount(String id) async {
    if (!_canQuerySupabase) {
      return const AdminMutationResult(
        success: false,
        message: 'Koneksi Supabase belum aktif.',
      );
    }
    try {
      final res =
          await SupabaseService.client
              .from('users')
              .delete()
              .eq('id', id)
              .select();
      if ((res as List).isEmpty) {
        return const AdminMutationResult(
          success: false,
          message:
              'Hapus akun ditolak oleh RLS Supabase. Jalankan supabase_admin_sync.sql untuk mengizinkan DELETE Admin pada tabel users.',
        );
      }
      await _logAudit(
        action: 'DELETE_USER',
        entityType: 'users',
        entityId: id,
        entityLabel: id,
      );
      return const AdminMutationResult(
        success: true,
        message: 'Akun pengguna berhasil dihapus dari tabel users.',
      );
    } catch (e) {
      return AdminMutationResult(success: false, message: _explainError(e));
    }
  }

  // ---------------------------------------------------------------------------
  // 9. AUDIT LOGS -> public.admin_audit_logs
  // ---------------------------------------------------------------------------
  static Future<List<AdminAuditLogItem>> getAuditLogs({int limit = 25}) async {
    if (!_canQuerySupabase) return const [];
    try {
      final res = await SupabaseService.client
          .from('admin_audit_logs')
          .select('*')
          .order('created_at', ascending: false)
          .limit(limit);
      return (res as List)
          .map((m) => AdminAuditLogItem.fromMap(Map<String, dynamic>.from(m)))
          .toList();
    } catch (e) {
      debugPrint('getAuditLogs error: $e');
      return const [];
    }
  }
}
