import 'package:dio/dio.dart';

/// Ajoute `X-App-Version` à chaque requête (ARCHITECTURE §6.1).
class VersionInterceptor extends Interceptor {
  final String version;
  VersionInterceptor(this.version);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers['X-App-Version'] = version;
    handler.next(options);
  }
}
