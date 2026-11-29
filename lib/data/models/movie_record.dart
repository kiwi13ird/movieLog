import 'rating_dto.dart';
import 'favorite_response_dto.dart';
import 'rating_request.dart';

class MovieRecordRequest {
  const MovieRecordRequest({
    required this.movieId,
    required this.score,
    this.comment,
    required this.addToFavorites,
  });
  final int movieId, score;
  final String? comment;
  final bool addToFavorites;
  Map<String, dynamic> toJson() => {
    'movieId': movieId,
    'score': validateServerScore(score.toDouble()),
    'comment': normalizedComment(comment),
    'addToFavorites': addToFavorites,
  };
}

class MovieRecordResponse {
  MovieRecordResponse.fromJson(Map<String, dynamic> j)
    : rating = RatingDto.fromJson(j['rating'] as Map<String, dynamic>),
      favorite = j['favorite'] == null
          ? null
          : FavoriteResponseDto.fromJson(j['favorite'] as Map<String, dynamic>);
  final RatingDto rating;
  final FavoriteResponseDto? favorite;
}
