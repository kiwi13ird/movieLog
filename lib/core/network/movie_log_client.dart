import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'safe_api_logging.dart';

/// v5 workbook API is independent of the TMDB token/client.
Dio createMovieLogClient() {
  final dio = Dio(
    BaseOptions(
      baseUrl: 'https://workbook.devnoco.com',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {'accept': 'application/json'},
    ),
  );
  if (kDebugMode) dio.interceptors.add(SafeApiLogging());
  return dio;
}
