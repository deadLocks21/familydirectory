import 'package:dio/dio.dart';

/// Bloque toute écriture pendant une observation (BRIEF §10.4).
///
/// Le serveur refuse déjà ces requêtes ; on les arrête ici pour ne pas partir
/// au nom de la personne observée et revenir avec un 403 après coup. C'est le
/// pendant exact de la garde de `requireAuth` : une seule règle, un seul
/// endroit, plutôt qu'un bouton grisé par écran qu'on finirait par oublier.
class ImpersonationInterceptor extends Interceptor {
  final bool Function() _isImpersonating;

  ImpersonationInterceptor(this._isImpersonating);

  static const _readMethods = {'GET', 'HEAD'};

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (_isImpersonating() && !_readMethods.contains(options.method.toUpperCase())) {
      handler.reject(
        DioException(
          requestOptions: options,
          response: Response(
            requestOptions: options,
            statusCode: 403,
            data: {
              'error': {'code': 'impersonation_read_only'},
            },
          ),
          type: DioExceptionType.badResponse,
        ),
      );
      return;
    }
    handler.next(options);
  }
}
