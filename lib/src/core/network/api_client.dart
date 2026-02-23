import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:farmpro_mobile/src/core/config/env.dart';
import 'package:farmpro_mobile/src/core/offline/offline_sync.dart';

final dioProvider = Provider<Dio>((ref) {
  final sync = ref.read(offlineSyncProvider.notifier);
  final dio = Dio(
    BaseOptions(
      baseUrl: Env.apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      headers: const {'Accept': 'application/json'},
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onResponse: (response, handler) async {
        final method = response.requestOptions.method.toUpperCase();
        if (method == 'GET' && response.data is Map<String, dynamic>) {
          await sync.cacheGetResponse(
            response.requestOptions.uri.path +
                (response.requestOptions.uri.query.isEmpty
                    ? ''
                    : '?${response.requestOptions.uri.query}'),
            response.data as Map<String, dynamic>,
          );
        } else if (method != 'GET') {
          await sync.markSynced();
        }
        handler.next(response);
      },
      onError: (error, handler) async {
        final request = error.requestOptions;
        final method = request.method.toUpperCase();
        final pathWithQuery = request.uri.path +
            (request.uri.query.isEmpty ? '' : '?${request.uri.query}');

        if (method == 'GET') {
          final cached = await sync.readCachedResponse(pathWithQuery);
          if (cached != null) {
            handler.resolve(
              Response(
                requestOptions: request,
                data: cached,
                statusCode: 200,
              ),
            );
            return;
          }
        } else if (['POST', 'PUT', 'PATCH', 'DELETE'].contains(method)) {
          final data = request.data is Map
              ? (request.data as Map).cast<String, dynamic>()
              : const <String, dynamic>{};
          await sync.enqueueFailedWrite(
              method: method, path: request.uri.path, data: data);
        }
        handler.next(error);
      },
    ),
  );
  return dio;
});
