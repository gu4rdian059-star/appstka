import 'dart:convert';
import 'dart:io';

class ApiResponse {
  static Future<void> sendJson(
    HttpResponse response, {
    required int statusCode,
    required Object body,
    String? requestId,
    Map<String, String>? extraHeaders,
  }) async {
    response.statusCode = statusCode;
    response.headers.contentType = ContentType.json;
    if (requestId != null && requestId.isNotEmpty) {
      response.headers.set('X-Request-Id', requestId);
    }
    if (extraHeaders != null) {
      for (final entry in extraHeaders.entries) {
        response.headers.set(entry.key, entry.value);
      }
    }
    response.write(jsonEncode(body));
    await response.close();
  }

  static Future<void> sendError(
    HttpResponse response, {
    required int statusCode,
    required String errorCode,
    required String message,
    String? requestId,
    Map<String, String>? extraHeaders,
  }) async {
    await sendJson(
      response,
      statusCode: statusCode,
      requestId: requestId,
      extraHeaders: extraHeaders,
      body: {
        'success': false,
        'error': errorCode,
        'code': errorCode,
        'message': message,
        'msg': message,
        if (requestId != null) 'request_id': requestId,
      },
    );
  }

  static Future<void> sendBytes(
    HttpResponse response, {
    required int statusCode,
    required List<int> bytes,
    ContentType? contentType,
    String? requestId,
    Map<String, String>? extraHeaders,
  }) async {
    response.statusCode = statusCode;
    if (contentType != null) {
      response.headers.contentType = contentType;
    }
    if (requestId != null && requestId.isNotEmpty) {
      response.headers.set('X-Request-Id', requestId);
    }
    if (extraHeaders != null) {
      for (final entry in extraHeaders.entries) {
        response.headers.set(entry.key, entry.value);
      }
    }
    response.add(bytes);
    await response.close();
  }
}
