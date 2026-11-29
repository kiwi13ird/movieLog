import 'package:dio/dio.dart';

import '../models/api_failure.dart';
import '../models/favorite_response_dto.dart';
import '../models/movie_record.dart';
import 'session_api_service.dart' show result;

class FavoriteApiService {
  FavoriteApiService(this.client);
  final Dio client;
  Future<List<FavoriteResponseDto>> fetchFavorites() async {
    final r = await client.get('/v8/favorites');
    final b = r.data;
    if (r.statusCode != 200 ||
        b is! Map ||
        b['isSuccess'] != true ||
        b['result'] is! List) {
      throw const ApiFailure('즐겨찾기 응답을 확인하지 못했습니다.');
    }
    return (b['result'] as List)
        .map(
          (e) =>
              FavoriteResponseDto.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  Future<bool> check(int id) async =>
      result(await client.get('/v8/favorites/$id'))['isFavorite'] as bool;
  Future<FavoriteResponseDto> add(int id) async => FavoriteResponseDto.fromJson(
    result(
      await client.post('/v8/favorites', data: {'movieId': id}),
      status: 201,
    ),
  );
  Future<void> remove(int id) async {
    final r = await client.delete('/v8/favorites/$id');
    final b = r.data;
    if (r.statusCode != 200 ||
        b is! Map ||
        b['isSuccess'] != true ||
        b['result'] != null) {
      throw const ApiFailure('해제 응답을 확인하지 못했습니다.');
    }
  }

  Future<MovieRecordResponse> createRecord(MovieRecordRequest request) async =>
      MovieRecordResponse.fromJson(
        result(
          await client.post('/v8/movie-records', data: request.toJson()),
          status: 201,
        ),
      );
}
