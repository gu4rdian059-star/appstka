import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../core/exceptions.dart';
import '../core/middleware.dart';

class RequestValidationMiddleware {
  final int maxJsonBodyBytes;
  final int maxStorageUploadBytes;

  const RequestValidationMiddleware({
    this.maxJsonBodyBytes = 256 * 1024, // 256 KB
    this.maxStorageUploadBytes = 5 * 1024 * 1024, // 5 MB
  });

  static const Set<String> _methodsWithBody = {
    'POST',
    'PUT',
    'PATCH',
    'DELETE',
  };

  Middleware get handler => (
    RequestContext ctx,
    Future<void> Function() next,
  ) async {
    // Abaikan pembacaan body untuk WebSocket Upgrade
    if (WebSocketTransformer.isUpgradeRequest(ctx.request)) {
      await next();
      return;
    }

    if (!_methodsWithBody.contains(ctx.method)) {
      await next();
      return;
    }

    final isStorageUpload = ctx.path.startsWith('/storage/v1/object/');
    final maxAllowedBytes =
        isStorageUpload ? maxStorageUploadBytes : maxJsonBodyBytes;

    // 1. Cek header Content-Length terlebih dahulu jika ada
    final contentLength = ctx.request.contentLength;
    if (contentLength > maxAllowedBytes) {
      throw PayloadTooLargeException(
        'Ukuran request ($contentLength bytes) melebihi batas maksimum ($maxAllowedBytes bytes).',
      );
    }

    // 2. Baca stream body dengan batas byte ketat (tanpa mengalokasikan memori jika melebihi batas)
    final builder = BytesBuilder(copy: false);
    var totalRead = 0;
    var exceeded = false;
    await for (final chunk in ctx.request) {
      totalRead += chunk.length;
      if (totalRead > maxAllowedBytes) {
        exceeded = true;
        if (totalRead > maxAllowedBytes * 4) {
          break;
        }
        continue;
      }
      builder.add(chunk);
    }

    if (exceeded) {
      throw PayloadTooLargeException(
        'Ukuran stream payload ($totalRead bytes) melebihi batas maksimum ($maxAllowedBytes bytes).',
      );
    }

    final bodyBytes = builder.takeBytes();
    ctx.setRawBodyBytes(bodyBytes);

    // 3. Validasi Content-Type dan sintaks JSON untuk endpoint non-Storage
    if (!isStorageUpload && bodyBytes.isNotEmpty) {
      final contentType =
          ctx.request.headers.contentType?.mimeType.toLowerCase() ?? '';
      if (contentType.isNotEmpty &&
          !contentType.contains('application/json') &&
          !contentType.contains('application/x-www-form-urlencoded') &&
          !contentType.contains('text/plain')) {
        throw ValidationException(
          'Content-Type "$contentType" tidak didukung untuk endpoint ini.',
          errorCode: 'UNSUPPORTED_MEDIA_TYPE',
          statusCode: HttpStatus.unsupportedMediaType,
        );
      }

      if (contentType.isEmpty || contentType.contains('application/json')) {
        try {
          final decodedStr = utf8.decode(bodyBytes);
          if (decodedStr.contains('\u0000')) {
            throw const ValidationException(
              'Payload mengandung karakter null byte ilegal.',
            );
          }
          jsonDecode(decodedStr);
        } on ValidationException {
          rethrow;
        } catch (_) {
          throw const ValidationException(
            'Format JSON pada request body tidak valid.',
            errorCode: 'INVALID_JSON',
          );
        }
      }
    }

    await next();
  };
}
