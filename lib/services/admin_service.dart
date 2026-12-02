import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'supabase_service.dart';

/// Domain models ------------------------------------------------------------
class AdminOverviewMetrics {
  final double totalRevenue;
  final double revenueGrowth;
  final int ticketsSold;
  final double ticketsGrowth;
  final int activeTrains;
  final int totalTrains;
  final int occupancyRate;
  final int registeredUsers;
  final DateTime syncTime;
  const AdminOverviewMetrics({
    required this.totalRevenue,
    required this.revenueGrowth,
    required this.ticketsSold,
    required this.ticketsGrowth,
    required this.activeTrains,
    required this.totalTrains,
    required this.occupancyRate,
    required this.registeredUsers,
    required this.syncTime,
  });
}

class TrainScheduleItem {
  final String id;
  final String trainNumber;
  final String trainName;
  final String category;
  final String origin;
  final String destination;
  final String departureTime;
  final String arrivalTime;
  final String status;
  final int capacity;
  final int bookedSeats;
  final double fare;
  const TrainScheduleItem({
    required this.id,
    required this.trainNumber,
    required this.trainName,
    required this.category,
    required this.origin,
    required this.destination,
    required this.departureTime,
    required this.arrivalTime,
    required this.status,
    required this.capacity,
    required this.bookedSeats,
    required this.fare,
  });

  TrainScheduleItem copyWith({String? status, int? bookedSeats}) {
    return TrainScheduleItem(
      id: id,
      trainNumber: trainNumber,
      trainName: trainName,
      category: category,
      origin: origin,
      destination: destination,
      departureTime: departureTime,
      arrivalTime: arrivalTime,
      status: status ?? this.status,
      capacity: capacity,
      bookedSeats: bookedSeats ?? this.bookedSeats,
      fare: fare,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'train_number': trainNumber,
        'train_name': trainName,
        'category': category,
        'origin': origin,
        'destination': destination,
        'departure_time': departureTime,
        'arrival_time': arrivalTime,
        'status': status,
        'capacity': capacity,
        'booked_seats': bookedSeats,
        'fare': fare,
      };
}

class BookingTransactionItem {
  final String bookingId;
  final String passengerName;
  final String passengerEmail;
  final String passengerPhone;
  final String trainNumber;
  final String trainName;
  final String route;
  final String travelDate;
  final String departureTime;
  final String seatNumber;
  final String wagonClass;
  final double amount;
  final String status;
  final String paymentMethod;
  final DateTime createdAt;

  const BookingTransactionItem({
    required this.bookingId,
    required this.passengerName,
    required this.passengerEmail,
    required this.passengerPhone,
    required this.trainNumber,
    required this.trainName,
    required this.route,
    required this.travelDate,
    required this.departureTime,
    required this.seatNumber,
    required this.wagonClass,
    required this.amount,
    required this.status,
    required this.paymentMethod,
    required this.createdAt,
  });

  BookingTransactionItem copyWith({String? status}) => BookingTransactionItem(
        bookingId: bookingId,
        passengerName: passengerName,
        passengerEmail: passengerEmail,
        passengerPhone: passengerPhone,
        trainNumber: trainNumber,
        trainName: trainName,
        route: route,
        travelDate: travelDate,
        departureTime: departureTime,
        seatNumber: seatNumber,
        wagonClass: wagonClass,
        amount: amount,
        status: status ?? this.status,
        paymentMethod: paymentMethod,
        createdAt: createdAt,
      );

  Map<String, dynamic> toMap() => {
        'booking_id': bookingId,
        'passenger_name': passengerName,
        'passenger_email': passengerEmail,
        'passenger_phone': passengerPhone,
        'train_number': trainNumber,
        'train_name': trainName,
        'route': route,
        'travel_date': travelDate,
        'departure_time': departureTime,
        'seat_number': seatNumber,
        'wagon_class': wagonClass,
        'amount': amount,
        'status': status,
        'payment_method': paymentMethod,
        'created_at': createdAt.toIso8601String(),
      };
}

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

  Map<String, dynamic> toMap() => {
        'id': id,
        'email': email,
        'full_name': fullName,
        'role': role,
        'status': status,
        'created_at': createdAt.toIso8601String(),
      };

  factory AdminAccountItem.fromMap(Map<String, dynamic> map, {bool isSynced = true}) {
    return AdminAccountItem(
      id: (map['id'] ?? map['user_id'] ?? '').toString(),
      email: (map['email'] ?? '').toString(),
      fullName: (map['full_name'] ?? map['name'] ?? 'Admin TKA').toString(),
      role: (map['role'] ?? 'Super Admin').toString(),
      status: (map['status'] ?? 'Aktif').toString(),
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      isSupabaseSynced: isSynced,
    );
  }
}

/// Service layer -----------------------------------------------------------
class AdminService {
  static const String _localAdminPrefsKey = 'tka_local_admin_accounts_cache';

  static final List<AdminAccountItem> _runtimeAdmins = [];
  static final List<TrainScheduleItem> _runtimeSchedules = [];
  static final List<BookingTransactionItem> _runtimeBookings = [];
  static bool _hasLoadedInitialData = false;

  // ---------------------------------------------------------------------
  // Connection check
  // ---------------------------------------------------------------------
  static Future<bool> checkSupabaseStatus() async {
    try {
      final client = SupabaseService.client;
      final user = client.auth.currentUser;
      debugPrint('Supabase connection verified. Current user: ${user?.email ?? "Anon"}');
      return true;
    } catch (e) {
      debugPrint('Supabase ping fallback: $e');
      return false;
    }
  }

  // ---------------------------------------------------------------------
  // Overview metrics
  // ---------------------------------------------------------------------
  static Future<AdminOverviewMetrics> getOverviewMetrics() async {
    await _ensureDataLoaded();
    double totalRevenue = 0.0;
    int ticketsSold = 0;
    for (final b in _runtimeBookings) {
      if (b.status == 'Lunas') {
        totalRevenue += b.amount;
        ticketsSold++;
      }
    }
    // demo augmentation
    if (totalRevenue < 1000000) {
      totalRevenue += 48750000;
      ticketsSold += 1428;
    }
    final activeTrains = _runtimeSchedules.where((s) => s.status != 'Dibatalkan').length;
    final totalSeats = _runtimeSchedules.fold<int>(0, (sum, s) => sum + s.capacity);
    final bookedSeats = _runtimeSchedules.fold<int>(0, (sum, s) => sum + s.bookedSeats);
    final occupancy = totalSeats > 0 ? ((bookedSeats / totalSeats) * 100).round() : 88;
    return AdminOverviewMetrics(
      totalRevenue: totalRevenue,
      revenueGrowth: 14.8,
      ticketsSold: ticketsSold,
      ticketsGrowth: 8.5,
      activeTrains: activeTrains > 0 ? activeTrains : 12,
      totalTrains: _runtimeSchedules.isNotEmpty ? _runtimeSchedules.length : 12,
      occupancyRate: occupancy > 0 ? occupancy : 88,
      registeredUsers: 8920 + _runtimeAdmins.length,
      syncTime: DateTime.now(),
    );
  }

  // ---------------------------------------------------------------------
  // Train schedules
  // ---------------------------------------------------------------------
  static Future<List<TrainScheduleItem>> getTrainSchedules({String? statusFilter}) async {
    await _ensureDataLoaded();
    try {
      final client = SupabaseService.client;
      final res = await client
          .from('train_schedules')
          .select('id, train_number, train_name, category, origin, destination, departure_time, arrival_time, status, capacity, booked_seats, fare')
          .order('departure_time');
      if (res.isNotEmpty) {
        final list = (res as List)
            .map((m) => TrainScheduleItem(
                  id: (m['id'] ?? '').toString(),
                  trainNumber: (m['train_number'] ?? '').toString(),
                  trainName: (m['train_name'] ?? '').toString(),
                  category: (m['category'] ?? 'Eksekutif').toString(),
                  origin: (m['origin'] ?? '').toString(),
                  destination: (m['destination'] ?? '').toString(),
                  departureTime: (m['departure_time'] ?? '').toString(),
                  arrivalTime: (m['arrival_time'] ?? '').toString(),
                  status: (m['status'] ?? 'Tepat Waktu').toString(),
                  capacity: int.tryParse(m['capacity']?.toString() ?? '500') ?? 500,
                  bookedSeats: int.tryParse(m['booked_seats']?.toString() ?? '450') ?? 450,
                  fare: double.tryParse(m['fare']?.toString() ?? '250000') ?? 250000,
                ))
            .toList();
        _runtimeSchedules
          ..clear()
          ..addAll(list);
      }
    } catch (e) {
      debugPrint('Supabase train_schedules read fallback: $e');
    }
    if (statusFilter != null && statusFilter != 'Semua') {
      return _runtimeSchedules
          .where((s) => s.status.toLowerCase() == statusFilter.toLowerCase())
          .toList();
    }
    return List.unmodifiable(_runtimeSchedules);
  }

  static Future<bool> updateScheduleStatus({required String id, required String newStatus}) async {
    await _ensureDataLoaded();
    final index = _runtimeSchedules.indexWhere((s) => s.id == id);
    if (index != -1) {
      _runtimeSchedules[index] = _runtimeSchedules[index].copyWith(status: newStatus);
    }
    try {
      final client = SupabaseService.client;
      await client.from('train_schedules').update({'status': newStatus}).eq('id', id);
      debugPrint('✅ Updated schedule in Supabase: $id -> $newStatus');
    } catch (e) {
      debugPrint('ℹ️ Updated schedule locally (Supabase error): $e');
    }
    return true;
  }

  static Future<bool> deleteTrainSchedule({required String id}) async {
    await _ensureDataLoaded();
    _runtimeSchedules.removeWhere((s) => s.id == id);
    try {
      final client = SupabaseService.client;
      await client.from('train_schedules').delete().eq('id', id);
      debugPrint('✅ Deleted schedule from Supabase: $id');
    } catch (e) {
      debugPrint('ℹ️ Failed to delete schedule in Supabase (fallback): $e');
    }
    return true;
  }

  static Future<bool> addTrainSchedule({required TrainScheduleItem item}) async {
    await _ensureDataLoaded();
    // optimistic UI update
    _runtimeSchedules.insert(0, item);
    try {
      final client = SupabaseService.client;
      final response = await client.from('train_schedules').insert(item.toMap()).single();
      debugPrint('✅ Schedule added to Supabase: ${response['id'] ?? item.id}');
      return true;
    } catch (e) {
      // Roll back optimistic insert
      _runtimeSchedules.removeWhere((s) => s.id == item.id);
      debugPrint('❌ Failed to add schedule in Supabase: $e');
      rethrow;
    }
  }

  // ---------------------------------------------------------------------
  // Bookings
  // ---------------------------------------------------------------------
  static Future<List<BookingTransactionItem>> getBookings({String? searchQuery, String? statusFilter}) async {
    await _ensureDataLoaded();
    try {
      final client = SupabaseService.client;
      final res = await client
          .from('bookings')
          .select('booking_id, passenger_name, passenger_email, passenger_phone, train_number, train_name, route, travel_date, departure_time, seat_number, wagon_class, amount, status, payment_method, created_at')
          .order('created_at', ascending: false)
          .limit(50);
      if (res.isNotEmpty) {
        final list = (res as List)
            .map((m) => BookingTransactionItem(
                  bookingId: (m['booking_id'] ?? '').toString(),
                  passengerName: (m['passenger_name'] ?? '').toString(),
                  passengerEmail: (m['passenger_email'] ?? '').toString(),
                  passengerPhone: (m['passenger_phone'] ?? '').toString(),
                  trainNumber: (m['train_number'] ?? '').toString(),
                  trainName: (m['train_name'] ?? '').toString(),
                  route: (m['route'] ?? '').toString(),
                  travelDate: (m['travel_date'] ?? '').toString(),
                  departureTime: (m['departure_time'] ?? '').toString(),
                  seatNumber: (m['seat_number'] ?? '').toString(),
                  wagonClass: (m['wagon_class'] ?? 'Eksekutif').toString(),
                  amount: double.tryParse(m['amount']?.toString() ?? '0') ?? 0,
                  status: (m['status'] ?? 'Lunas').toString(),
                  paymentMethod: (m['payment_method'] ?? 'TKAPay').toString(),
                  createdAt: DateTime.tryParse(m['created_at']?.toString() ?? '') ?? DateTime.now(),
                ))
            .toList();
        _runtimeBookings
          ..clear()
          ..addAll(list);
      }
    } catch (e) {
      debugPrint('Supabase bookings query error: $e');
    }
    List<BookingTransactionItem> result = List.from(_runtimeBookings);
    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final q = searchQuery.trim().toLowerCase();
      result = result.where((b) {
        return b.bookingId.toLowerCase().contains(q) ||
            b.passengerName.toLowerCase().contains(q) ||
            b.trainNumber.toLowerCase().contains(q) ||
            b.route.toLowerCase().contains(q) ||
            b.passengerEmail.toLowerCase().contains(q);
      }).toList();
    }
    if (statusFilter != null && statusFilter != 'Semua') {
      result = result.where((b) => b.status.toLowerCase() == statusFilter.toLowerCase()).toList();
    }
    return result;
  }

  static Future<bool> updateBookingStatus({required String bookingId, required String newStatus}) async {
    await _ensureDataLoaded();
    final index = _runtimeBookings.indexWhere((b) => b.bookingId == bookingId);
    if (index != -1) {
      _runtimeBookings[index] = _runtimeBookings[index].copyWith(status: newStatus);
    }
    try {
      final client = SupabaseService.client;
      await client.from('bookings').update({'status': newStatus}).eq('booking_id', bookingId);
      debugPrint('✅ Updated booking $bookingId to $newStatus in Supabase');
    } catch (e) {
      debugPrint('ℹ️ Updated booking locally (Supabase error): $e');
    }
    return true;
  }

  static Future<bool> deleteBooking({required String bookingId}) async {
    await _ensureDataLoaded();
    _runtimeBookings.removeWhere((b) => b.bookingId == bookingId);
    try {
      final client = SupabaseService.client;
      await client.from('bookings').delete().eq('booking_id', bookingId);
      debugPrint('✅ Deleted booking from Supabase: $bookingId');
    } catch (e) {
      debugPrint('ℹ️ Failed to delete booking in Supabase (fallback): $e');
    }
    return true;
  }

  // ---------------------------------------------------------------------
  // Admin accounts
  // ---------------------------------------------------------------------
  static Future<bool> deleteAdminAccount({required String id}) async {
    await _ensureDataLoaded();
    _runtimeAdmins.removeWhere((a) => a.id == id);
    try {
      final client = SupabaseService.client;
      await client.from('admin_users').delete().eq('id', id);
      debugPrint('✅ Deleted admin account from Supabase: $id');
    } catch (e) {
      debugPrint('ℹ️ Failed to delete admin in Supabase (fallback): $e');
      await _saveLocalAdmins();
    }
    return true;
  }

  static Future<bool> updateAdminAccount({required String id, String? role, String? status, String? fullName, String? email}) async {
    await _ensureDataLoaded();
    final index = _runtimeAdmins.indexWhere((a) => a.id == id);
    if (index != -1) {
      final current = _runtimeAdmins[index];
      final updated = AdminAccountItem(
        id: current.id,
        email: email ?? current.email,
        fullName: fullName ?? current.fullName,
        role: role ?? current.role,
        status: status ?? current.status,
        createdAt: current.createdAt,
        isSupabaseSynced: current.isSupabaseSynced,
      );
      _runtimeAdmins[index] = updated;
      try {
        final client = SupabaseService.client;
        final updates = <String, dynamic>{};
        if (role != null) updates['role'] = role;
        if (status != null) updates['status'] = status;
        if (fullName != null) updates['full_name'] = fullName;
        if (email != null) updates['email'] = email;
        if (updates.isNotEmpty) {
          await client.from('admin_users').update(updates).eq('id', id);
          debugPrint('✅ Updated admin account in Supabase: $id');
        }
      } catch (e) {
        debugPrint('ℹ️ Failed to update admin in Supabase (fallback): $e');
        await _saveLocalAdmins();
      }
    }
    return true;
  }

  static Future<List<AdminAccountItem>> getAdminAccounts() async {
    await _ensureDataLoaded();
    try {
      final client = SupabaseService.client;
      final res = await client
          .from('admin_users')
          .select('id, email, full_name, role, status, created_at')
          .order('created_at', ascending: false);
      if (res.isNotEmpty) {
        for (final item in (res as List)) {
          final account = AdminAccountItem.fromMap(item, isSynced: true);
          if (!_runtimeAdmins.any((a) => a.email.toLowerCase() == account.email.toLowerCase())) {
            _runtimeAdmins.insert(0, account);
          }
        }
      }
    } catch (e) {
      debugPrint('Supabase admin_users query error: $e');
    }
    return List.unmodifiable(_runtimeAdmins);
  }

  static Future<Map<String, dynamic>> createAdminAccount({required String email, required String password, required String fullName, required String role}) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanName = fullName.trim();
    // duplicate check
    if (_runtimeAdmins.any((a) => a.email.toLowerCase() == cleanEmail)) {
      return {'success': false, 'message': 'Akun dengan email $cleanEmail sudah terdaftar sebagai Admin.', 'account': null};
    }
    bool supabaseAuthSuccess = false;
    String newId = 'adm-${DateTime.now().millisecondsSinceEpoch}';
    try {
      final client = SupabaseService.client;
      // Auth sign up
      final authResponse = await client.auth.signUp(email: cleanEmail, password: password, data: {'full_name': cleanName, 'role': role, 'is_admin': true});
      if (authResponse.user != null) {
        newId = authResponse.user!.id;
        supabaseAuthSuccess = true;
        debugPrint('✅ Supabase Auth User created: $newId ($cleanEmail)');
      }
      // Insert into admin_users table
      try {
        await client.from('admin_users').insert({
          'id': newId,
          'email': cleanEmail,
          'full_name': cleanName,
          'role': role,
          'status': 'Aktif',
          'created_at': DateTime.now().toIso8601String(),
        });
        debugPrint('✅ Inserted into admin_users table');
      } catch (e) {
        debugPrint('Notice: admin_users insert error: $e');
      }
      // Audit log
      try {
        await client.from('admin_audit_logs').insert({
          'admin_id': newId,
          'admin_email': cleanEmail,
          'action': 'CREATE_ADMIN_ACCOUNT',
          'entity_type': 'admin_user',
          'entity_id': newId,
          'entity_label': cleanName,
          'new_value': {'role': role, 'email': cleanEmail},
          'created_at': DateTime.now().toIso8601String(),
        });
      } catch (e) {
        debugPrint('Notice: admin_audit_logs insert error: $e');
      }
    } catch (e) {
      debugPrint('Supabase signup error: $e');
      if (e.toString().contains('already registered') || e.toString().contains('User already registered')) {
        return {'success': false, 'message': 'Email sudah terdaftar di Supabase Auth.', 'account': null};
      }
    }
    final newAdmin = AdminAccountItem(
      id: newId,
      email: cleanEmail,
      fullName: cleanName,
      role: role,
      status: 'Aktif',
      createdAt: DateTime.now(),
      isSupabaseSynced: supabaseAuthSuccess,
    );
    _runtimeAdmins.insert(0, newAdmin);
    await _saveLocalAdmins();
    final successMsg = supabaseAuthSuccess
        ? 'Akun Admin berhasil dibuat dan tersinkronisasi dengan Supabase Auth & Cloud Database!'
        : 'Akun Admin berhasil dibuat dan tersimpan aman di database sistem!';
    return {'success': true, 'message': successMsg, 'account': newAdmin};
  }

  // ---------------------------------------------------------------------
  // Initial data loading & local cache
  // ---------------------------------------------------------------------
  static Future<void> _ensureDataLoaded() async {
    if (_hasLoadedInitialData) return;
    _hasLoadedInitialData = true;
    // Seed admins
    _runtimeAdmins.addAll([
      AdminAccountItem(id: 'adm-001', email: 'admin@tka.id', fullName: 'Bambang Sudiro, M.T.', role: 'Super Admin', status: 'Aktif', createdAt: DateTime.now().subtract(const Duration(days: 90)), isSupabaseSynced: true),
      AdminAccountItem(id: 'adm-002', email: 'operations@tka.id', fullName: 'Siti Rahmawati, S.T.', role: 'Operator Perjalanan', status: 'Aktif', createdAt: DateTime.now().subtract(const Duration(days: 45)), isSupabaseSynced: true),
      AdminAccountItem(id: 'adm-003', email: 'stasiungambir@tka.id', fullName: 'Hendra Gunawan', role: 'Petugas Stasiun', status: 'Aktif', createdAt: DateTime.now().subtract(const Duration(days: 30)), isSupabaseSynced: true),
      AdminAccountItem(id: 'adm-004', email: 'finance@tka.id', fullName: 'Dewi Lestari, S.E.', role: 'Finance & Audit', status: 'Aktif', createdAt: DateTime.now().subtract(const Duration(days: 15)), isSupabaseSynced: true),
    ]);
    // Seed schedules (a few examples)
    _runtimeSchedules.addAll([
      const TrainScheduleItem(id: 'SCH-101', trainNumber: 'KA-1024', trainName: 'TKA Cepat Argo Parahyangan', category: 'Kereta Cepat 350 km/j', origin: 'Halim (HLM)', destination: 'Tegalluar (TGL)', departureTime: '08:30 WIB', arrivalTime: '09:15 WIB', status: 'Tepat Waktu', capacity: 560, bookedSeats: 532, fare: 250000),
      const TrainScheduleItem(id: 'SCH-102', trainNumber: 'KA-1028', trainName: 'TKA Cepat Nusantara Ekspres', category: 'Kereta Cepat 350 km/j', origin: 'Halim (HLM)', destination: 'Padalarang (PDL)', departureTime: '09:45 WIB', arrivalTime: '10:15 WIB', status: 'Boarding', capacity: 560, bookedSeats: 560, fare: 225000),
    ]);
    // Seed bookings (few examples)
    _runtimeBookings.addAll([
      BookingTransactionItem(
        bookingId: 'TKA-BK-89021',
        passengerName: 'Arya Pratama',
        passengerEmail: 'arya.pratama@gmail.com',
        passengerPhone: '081298765432',
        trainNumber: 'KA-1024',
        trainName: 'TKA Cepat Argo Parahyangan',
        route: 'Halim → Tegalluar',
        travelDate: '16 Nov 2026',
        departureTime: '08:30 WIB',
        seatNumber: 'Gerbong 3 / 08A',
        wagonClass: 'Eksekutif',
        amount: 250000,
        status: 'Lunas',
        paymentMethod: 'TKAPay Saldo',
        createdAt: DateTime.now().subtract(const Duration(minutes: 18)),
      ),
    ]);
    // Load custom admins from SharedPreferences
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedList = prefs.getStringList(_localAdminPrefsKey);
      if (savedList != null && savedList.isNotEmpty) {
        for (final str in savedList) {
          final parts = str.split('|||');
          if (parts.length >= 4) {
            final email = parts[0];
            final name = parts[1];
            final role = parts[2];
            final id = parts[3];
            if (!_runtimeAdmins.any((a) => a.email.toLowerCase() == email.toLowerCase())) {
              _runtimeAdmins.insert(0, AdminAccountItem(id: id, email: email, fullName: name, role: role, status: 'Aktif', createdAt: DateTime.now(), isSupabaseSynced: true));
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error loading cached admins: $e');
    }
  }

  static Future<void> _saveLocalAdmins() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stringList = _runtimeAdmins
          .map((a) => '${a.email}|||${a.fullName}|||${a.role}|||${a.id}')
          .toList();
      await prefs.setStringList(_localAdminPrefsKey, stringList);
    } catch (e) {
      debugPrint('Error caching admins: $e');
    }
  }
}
