import 'package:flutter/foundation.dart';

import '../core/utils/safe_notify.dart';
import '../data/models/tmdb_movie_dto.dart';
import '../data/services/tmdb_movie_service.dart';

class PagedMoviesViewModel extends ChangeNotifier with SafeNotify {
  PagedMoviesViewModel(this.api);
  final TmdbMovieService api;
  List<TmdbMovieDto> movies = [];
  List<TmdbGenreDto> genres = [];
  ({List<int> genres, String query}) criteria = (genres: <int>[], query: '');
  bool loading = false, loadingMore = false, started = false;
  String? error, loadMoreError;
  int nextPage = 1, totalPages = 1, generation = 0;
  bool get hasMore => started && nextPage <= totalPages;
  Future<void> loadGenres() async {
    try {
      final v = await api.fetchGenres();
      if (!isDisposed) {
        genres = v;
        notifyIfAlive();
      }
    } catch (_) {}
  }

  Future<void> loadInitial({
    List<int>? genreIds,
    String query = '',
    bool search = false,
  }) async {
    if (isDisposed) return;
    final g = ++generation;
    _search = search;
    criteria = (genres: List<int>.of(genreIds ?? []), query: query.trim());
    movies = [];
    nextPage = 1;
    totalPages = 1;
    error = null;
    loadMoreError = null;
    loadingMore = false;
    started = false;
    if (search && criteria.query.isEmpty) {
      loading = false;
      notifyIfAlive();
      return;
    }
    loading = true;
    notifyIfAlive();
    await _fetch(g, 1, initial: true);
  }

  bool _search = false;
  Future<void> loadNextPage() async {
    if (isDisposed || loading || loadingMore || !hasMore) return;
    loadingMore = true;
    loadMoreError = null;
    notifyIfAlive();
    await _fetch(generation, nextPage, initial: false);
  }

  Future<void> retryInitial() => loadInitial(
    genreIds: criteria.genres,
    query: criteria.query,
    search: _search,
  );
  Future<void> _fetch(int g, int page, {required bool initial}) async {
    final c = criteria;
    try {
      final result = _search
          ? await api.searchMovies(c.query, page: page)
          : await api.discoverMovies(page: page, genreIds: c.genres);
      if (isDisposed || g != generation) return;
      final ids = movies.map((m) => m.id).toSet();
      movies = [...movies, ...result.results.where((m) => ids.add(m.id))];
      nextPage = page + 1;
      totalPages = result.totalPages.clamp(0, 500);
      started = true;
    } catch (_) {
      if (!isDisposed && g == generation) {
        if (initial) {
          error = '영화를 불러오지 못했습니다.';
        } else {
          loadMoreError = '$page페이지를 불러오지 못했습니다. 연결을 확인하고 재시도해 주세요.';
        }
      }
    } finally {
      if (!isDisposed && g == generation) {
        loading = false;
        loadingMore = false;
        notifyIfAlive();
      }
    }
  }
}
