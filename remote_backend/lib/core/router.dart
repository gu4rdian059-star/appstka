import 'middleware.dart';
import 'response.dart';

class _RouteEntry {
  final Set<String> methods;
  final String? exactPath;
  final String? prefixPath;
  final RouteHandler handler;

  const _RouteEntry({
    required this.methods,
    this.exactPath,
    this.prefixPath,
    required this.handler,
  });

  bool matches(String method, String path) {
    if (!methods.contains('*') && !methods.contains(method.toUpperCase())) {
      return false;
    }
    if (exactPath != null) {
      return path == exactPath;
    }
    if (prefixPath != null) {
      return path == prefixPath || path.startsWith(prefixPath!);
    }
    return false;
  }
}

class BackendRouter {
  final List<_RouteEntry> _routes = [];
  RouteHandler? _fallbackHandler;

  void addExact(List<String> methods, String path, RouteHandler handler) {
    _routes.add(
      _RouteEntry(
        methods: methods.map((m) => m.toUpperCase()).toSet(),
        exactPath: path,
        handler: handler,
      ),
    );
  }

  void addPrefix(List<String> methods, String prefix, RouteHandler handler) {
    _routes.add(
      _RouteEntry(
        methods: methods.map((m) => m.toUpperCase()).toSet(),
        prefixPath: prefix,
        handler: handler,
      ),
    );
  }

  void setFallback(RouteHandler handler) {
    _fallbackHandler = handler;
  }

  Future<void> dispatch(RequestContext ctx) async {
    for (final route in _routes) {
      if (route.matches(ctx.method, ctx.path)) {
        await route.handler(ctx);
        return;
      }
    }

    if (_fallbackHandler != null) {
      await _fallbackHandler!(ctx);
      return;
    }

    await ApiResponse.sendError(
      ctx.response,
      statusCode: 404,
      errorCode: 'ROUTE_NOT_FOUND',
      message: 'Endpoint ${ctx.method} ${ctx.path} tidak ditemukan.',
      requestId: ctx.requestId,
    );
  }
}
