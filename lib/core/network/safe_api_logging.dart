import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Records only route templates and result metadata, never headers or bodies.
class SafeApiLogging extends Interceptor {
  String _route(RequestOptions r) {
    final path = r.uri.path;
    if (RegExp(r'^/v8/(favorites|ratings)(/[0-9]+)?$').hasMatch(path)) {
      return path.replaceAll(RegExp(r'/[0-9]+$'), '/:id');
    }
    if (path == '/v8/movie-records' || path == '/v8/members/me') {
      return path;
    }
    return '/v8/[개인정보 경로 생략]';
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    debugPrint(
      '[MovieLog 요청] ${options.method} ${_route(options)} Authorization=*** body=비공개',
    );
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final data = response.data;
    final code = data is Map ? data['code'] : null;
    final result = data is Map ? data['result'] : null;
    final shape = result is List
        ? '목록 ${result.length}개'
        : result is Map && result.containsKey('rating')
        ? 'rating + favorite=${result['favorite'] == null ? "null" : "있음"}'
        : '본문 생략';
    debugPrint(
      '[MovieLog 응답] ${response.statusCode} ${_route(response.requestOptions)} code=$code $shape',
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final data = err.response?.data;
    final code = data is Map ? data['code'] : null;
    debugPrint(
      '[MovieLog 오류] ${_route(err.requestOptions)} status=${err.response?.statusCode} code=$code type=${err.type.name}',
    );
    handler.next(err);
  }
}
