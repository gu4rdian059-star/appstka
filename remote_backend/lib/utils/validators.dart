class Validators {
  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$',
  );

  static final RegExp _safeIdentifierRegex = RegExp(r'^[a-zA-Z0-9_]+$');

  static final RegExp _otpRegex = RegExp(r'^\d{6}$');

  static final RegExp _hexTokenRegex = RegExp(r'^[a-fA-F0-9]{32,128}$');

  /// Validasi format email yang aman dan bebas header injection.
  static bool isValidEmail(String? email) {
    if (email == null) return false;
    final clean = email.trim();
    if (clean.isEmpty || clean.length > 160) return false;
    if (clean.contains('\r') ||
        clean.contains('\n') ||
        clean.contains('\u0000')) {
      return false;
    }
    return _emailRegex.hasMatch(clean);
  }

  /// Validasi kode OTP 6 digit.
  static bool isValidSixDigitOtp(String? otp) {
    if (otp == null) return false;
    return _otpRegex.hasMatch(otp.trim());
  }

  /// Validasi format reset_token hex.
  static bool isValidResetToken(String? token) {
    if (token == null) return false;
    return _hexTokenRegex.hasMatch(token.trim());
  }

  /// Validasi kekuatan password baru (minimal 8 karakter, mengandung huruf & angka).
  static ({bool valid, String? reason}) validatePasswordStrength(
    String? password,
  ) {
    if (password == null || password.isEmpty) {
      return (valid: false, reason: 'Kata sandi baru wajib diisi.');
    }
    if (password.length < 8) {
      return (
        valid: false,
        reason: 'Kata sandi baru minimal harus 8 karakter.',
      );
    }
    if (password.length > 128) {
      return (
        valid: false,
        reason: 'Kata sandi baru tidak boleh melebihi 128 karakter.',
      );
    }
    final hasLetter = RegExp(r'[A-Za-z]').hasMatch(password);
    final hasDigit = RegExp(r'\d').hasMatch(password);
    if (!hasLetter || !hasDigit) {
      return (
        valid: false,
        reason: 'Kata sandi baru wajib mengandung kombinasi huruf dan angka.',
      );
    }
    return (valid: true, reason: null);
  }

  /// Cek apakah path mengandung indikasi path traversal atau karakter berbahaya.
  static bool hasPathTraversalOrMaliciousChars(
    String path, [
    String query = '',
  ]) {
    final decodedPath = Uri.decodeFull(path);
    final decodedQuery = Uri.decodeFull(query);
    if (decodedPath.contains('..') ||
        decodedPath.contains('\u0000') ||
        decodedPath.contains('\\')) {
      return true;
    }
    if (decodedQuery.contains('\u0000')) {
      return true;
    }
    return false;
  }

  /// Allowlist tabel PostgREST beserta HTTP method yang diizinkan.
  static const Map<String, Set<String>> allowedPostgrestTables = {
    'stations': {'GET', 'POST', 'PATCH', 'DELETE'},
    'trains': {'GET', 'POST', 'PATCH', 'DELETE'},
    'train_schedules': {'GET', 'POST', 'PATCH', 'DELETE'},
    'users': {'GET', 'POST', 'PATCH', 'DELETE'},
    'bookings': {'GET', 'POST', 'PATCH', 'DELETE'},
    'payments': {'GET', 'POST', 'PATCH', 'DELETE'},
    'cancellations': {'GET', 'POST', 'PATCH', 'DELETE'},
    'recent_searches': {'GET', 'POST', 'PATCH', 'DELETE'},
    'train_notifications': {'GET', 'POST', 'PATCH'},
    'admin_audit_logs': {'GET', 'POST'},
  };

  /// Allowlist kolom per tabel PostgREST (selaras 100% dengan SecurityGuard & skema Supabase appstka)
  /// untuk mencegah injeksi kolom liar dan memastikan kolom password tidak pernah tersimpan.
  static const Map<String, Set<String>> allowedColumnsByTable = {
    'stations': {
      'code',
      'name',
      'city',
      'region',
      'created_at',
    },
    'trains': {
      'id',
      'train_code',
      'train_name',
      'train_type',
      'description',
      'image_url',
      'is_active',
      'created_at',
    },
    'train_schedules': {
      'id',
      'train_number',
      'name',
      'train_name',
      'category',
      'origin',
      'destination',
      'origin_code',
      'origin_name',
      'origin_city',
      'dest_code',
      'dest_name',
      'dest_city',
      'departure_time',
      'arrival_time',
      'duration',
      'base_fare',
      'fare',
      'status',
      'capacity',
      'booked_seats',
      'available_classes',
      'available_seats',
      'created_at',
    },
    'users': {
      'id',
      'email',
      'full_name',
      'username',
      'phone',
      'nik',
      'birth_date',
      'gender',
      'document_type',
      'avatar_url',
      'balance',
      'points',
      'tier',
      'role',
      'is_active',
      'last_login_at',
      'created_at',
      'updated_at',
    },
    'bookings': {
      'id',
      'booking_id',
      'booking_code',
      'user_id',
      'passenger_name',
      'passenger_email',
      'passenger_phone',
      'passenger_nik',
      'passenger_type',
      'train_number',
      'train_name',
      'train_code',
      'train_class',
      'wagon_class',
      'wagon_number',
      'route',
      'origin_code',
      'origin_name',
      'origin_city',
      'dest_code',
      'dest_name',
      'dest_city',
      'destination_code',
      'destination_name',
      'travel_date',
      'departure_date',
      'departure_time',
      'arrival_time',
      'seat_number',
      'amount',
      'total_amount',
      'total_price',
      'status',
      'payment_method',
      'va_number',
      'cancel_reason',
      'refund_amount',
      'qr_code_url',
      'created_at',
      'updated_at',
    },
    'payments': {
      'id',
      'payment_id',
      'booking_id',
      'booking_code',
      'user_id',
      'transaction_id',
      'payment_method',
      'payment_channel',
      'reference_number',
      'virtual_account',
      'amount',
      'status',
      'paid_at',
      'created_at',
      'updated_at',
    },
    'cancellations': {
      'id',
      'booking_id',
      'booking_code',
      'user_id',
      'reason',
      'refund_amount',
      'status',
      'created_at',
    },
    'recent_searches': {
      'id',
      'user_id',
      'origin_code',
      'origin_name',
      'dest_code',
      'dest_name',
      'destination_code',
      'destination_name',
      'travel_date',
      'departure_date',
      'passengers',
      'created_at',
    },
    'train_notifications': {
      'id',
      'user_id',
      'recipient_email',
      'trip_id',
      'train_number',
      'train_name',
      'event_type',
      'event_dedup_key',
      'title',
      'message',
      'is_read',
      'brevo_status',
      'brevo_message_id',
      'brevo_error',
      'created_at',
    },
    'admin_audit_logs': {
      'id',
      'admin_id',
      'admin_email',
      'action',
      'entity_type',
      'entity_id',
      'entity_label',
      'new_value',
      'created_at',
    },
  };

  /// Validasi apakah nama tabel dan HTTP method diizinkan pada PostgREST proxy.
  static ({bool allowed, String? tableName, String? error})
  validatePostgrestRoute({required String path, required String method}) {
    if (!path.startsWith('/rest/v1/')) {
      return (
        allowed: false,
        tableName: null,
        error: 'Path bukan merupakan endpoint PostgREST yang valid.',
      );
    }

    final remainder = path.substring('/rest/v1/'.length);
    if (remainder.isEmpty || remainder.contains('/')) {
      // Blokir /rest/v1/rpc/* atau sub-path ilegal
      return (
        allowed: false,
        tableName: null,
        error: 'Akses ke resource atau RPC tersebut tidak diizinkan.',
      );
    }

    final table = remainder.trim();
    if (!_safeIdentifierRegex.hasMatch(table)) {
      return (
        allowed: false,
        tableName: null,
        error: 'Nama resource tidak valid.',
      );
    }

    final allowedMethods = allowedPostgrestTables[table];
    if (allowedMethods == null) {
      return (
        allowed: false,
        tableName: table,
        error: 'Tabel "$table" tidak termasuk dalam allowlist akses.',
      );
    }

    final upperMethod = method.toUpperCase();
    if (!allowedMethods.contains(upperMethod)) {
      return (
        allowed: false,
        tableName: table,
        error: 'HTTP method $upperMethod tidak diizinkan pada tabel "$table".',
      );
    }

    return (allowed: true, tableName: table, error: null);
  }

  /// Validasi query parameters pada PostgREST untuk mencegah injeksi operator berbahaya.
  static ({bool valid, String? error}) validatePostgrestQueryParams(Uri uri) {
    final rawQuery = uri.query;
    if (rawQuery.length > 2048) {
      return (valid: false, error: 'Query parameter terlalu panjang.');
    }

    final decoded = Uri.decodeQueryComponent(rawQuery);
    final lower = decoded.toLowerCase();
    const forbiddenPatterns = [
      '<script',
      'javascript:',
      'union select',
      'drop table',
      'alter table',
      'truncate table',
      'pg_sleep',
      'information_schema',
      'tka_reset_user_password',
      '--',
      ';',
    ];
    for (final pattern in forbiddenPatterns) {
      if (lower.contains(pattern)) {
        return (
          valid: false,
          error:
              'Query parameter mengandung pola yang ditolak oleh kebijakan keamanan.',
        );
      }
    }
    return (valid: true, error: null);
  }
}
