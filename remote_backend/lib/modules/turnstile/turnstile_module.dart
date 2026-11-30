import '../../core/exceptions.dart';
import '../../core/middleware.dart';
import '../../core/response.dart';
import '../../core/router.dart';
import '../../services/turnstile_service.dart';

class TurnstileModule {
  final BackendTurnstileService turnstileService;

  const TurnstileModule({required this.turnstileService});

  void registerRoutes(BackendRouter router) {
    // Endpoint standar baru sesuai Bagian 9 Spesifikasi
    router.addExact(['POST'], '/api/security/turnstile/verify', handleVerify);
    // Alias backward-compatible untuk Flutter client
    router.addExact(['POST'], '/turnstile/verify', handleVerify);
  }

  Future<void> handleVerify(RequestContext ctx) async {
    final body = ctx.jsonBody;
    final token =
        (body['token'] ?? body['response'] ?? body['cf-turnstile-response'])
            ?.toString()
            .trim() ??
        '';
    final expectedAction = body['action']?.toString().trim();

    if (token.isEmpty) {
      throw const ValidationException(
        'Token Cloudflare Turnstile wajib disertakan.',
        errorCode: 'MISSING_TURNSTILE_TOKEN',
      );
    }

    final result = await turnstileService.verifyToken(
      token: token,
      remoteIp: ctx.clientIp,
      expectedAction: expectedAction,
    );

    await ApiResponse.sendJson(
      ctx.response,
      statusCode: result.verified ? 200 : 400,
      requestId: ctx.requestId,
      body: {
        'success': result.verified,
        'verified': result.verified,
        'message': result.message,
        if (result.errorCodes.isNotEmpty) 'error-codes': result.errorCodes,
      },
    );
  }
}
