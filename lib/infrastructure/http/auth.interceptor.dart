import 'package:dio/dio.dart';
import 'package:family_directory/core/domain/model/session.dart';

/// Ajoute `Authorization: Bearer <jwt>` + `X-Device-Id` sur les routes protégées
/// (ARCHITECTURE §6.1). Lecture paresseuse de la session → survit aux login/logout.
class AuthInterceptor extends Interceptor {
  final Session? Function() _session;
  final void Function()? onUnauthorized;

  AuthInterceptor(this._session, {this.onUnauthorized});

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final path = options.path;
    final isPublicAuth = path.startsWith('/auth/');
    if (!isPublicAuth) {
      final session = _session();
      if (session != null) {
        options.headers['Authorization'] = 'Bearer ${session.jwt}';
        options.headers['X-Device-Id'] = session.device.id;
      }
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final data = err.response?.data;
    final code = data is Map ? (data['error']?['code'] as String?) : null;
    if (err.response?.statusCode == 401 && code == 'invalid_token') {
      onUnauthorized?.call();
    }
    handler.next(err);
  }
}
