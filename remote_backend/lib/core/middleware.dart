import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

class AuthenticatedUser {
  final String id;
  final String email;
  final String role;
  final String rawAccessToken;

  const AuthenticatedUser({
    required this.id,
    required this.email,
    required this.role,
    required this.rawAccessToken,
  });
}

class RequestContext {
  final HttpRequest request;
  final String requestId;
  final DateTime startedAt;
  final String clientIp;

  Uint8List? _rawBodyBytes;
  Map<String, dynamic>? _jsonBody;
  AuthenticatedUser? authenticatedUser;

  RequestContext({
    required this.request,
    required this.requestId,
    required this.startedAt,
    required this.clientIp,
  });

  HttpResponse get response => request.response;
  String get method => request.method.toUpperCase();
  String get path => request.uri.path;
  Uri get uri => request.uri;

  Uint8List get rawBodyBytes => _rawBodyBytes ?? Uint8List(0);

  void setRawBodyBytes(Uint8List bytes) {
    _rawBodyBytes = bytes;
  }

  Map<String, dynamic> get jsonBody {
    if (_jsonBody != null) return _jsonBody!;
    final bytes = rawBodyBytes;
    if (bytes.isEmpty) {
      _jsonBody = <String, dynamic>{};
      return _jsonBody!;
    }
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is Map<String, dynamic>) {
      _jsonBody = decoded;
      return _jsonBody!;
    }
    if (decoded is Map) {
      _jsonBody = Map<String, dynamic>.from(decoded);
      return _jsonBody!;
    }
    _jsonBody = <String, dynamic>{};
    return _jsonBody!;
  }
}

typedef RouteHandler = Future<void> Function(RequestContext ctx);

typedef Middleware =
    Future<void> Function(RequestContext ctx, Future<void> Function() next);

class MiddlewarePipeline {
  final List<Middleware> _middlewares;

  const MiddlewarePipeline(this._middlewares);

  Future<void> execute(RequestContext ctx, RouteHandler finalHandler) async {
    Future<void> dispatch(int index) async {
      if (index >= _middlewares.length) {
        await finalHandler(ctx);
        return;
      }
      await _middlewares[index](ctx, () => dispatch(index + 1));
    }

    await dispatch(0);
  }
}
