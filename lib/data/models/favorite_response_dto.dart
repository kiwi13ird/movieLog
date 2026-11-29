class FavoriteResponseDto {
  const FavoriteResponseDto(this.favoriteId, this.movieId, this.createdAt);
  final int favoriteId, movieId;
  final DateTime createdAt;
  factory FavoriteResponseDto.fromJson(Map<String, dynamic> j) =>
      FavoriteResponseDto(
        (j['favoriteId'] as num).toInt(),
        (j['movieId'] as num).toInt(),
        DateTime.parse(j['createdAt'] as String),
      );
}
